import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/imported_note.dart';
import '../models/note.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  DatabaseHelper._init();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDB();

    return _database!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'notes.db');

    return await openDatabase(
      path,
      version: 5, // v5: índices SQLite para rendimiento
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT,
            user_id TEXT,
            firestore_id TEXT,
            sync_status TEXT DEFAULT 'pending',
            is_pinned INTEGER DEFAULT 0,
            content_hash TEXT
          )
        ''');
        await _createIndexes(db);
        await db.execute('''
          CREATE TABLE imported_notes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content_hash TEXT NOT NULL,
            title TEXT NOT NULL,
            source_user_id TEXT,
            imported_by_user_id TEXT,
            created_note_id INTEGER,
            imported_at TEXT NOT NULL,
            sync_status TEXT DEFAULT 'pending',
            firestore_id TEXT
          )
        ''');
        await _createImportedIndexes(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Toda la migración dentro de una transacción para atomicidad
        await db.transaction((txn) async {
          if (oldVersion < 2) {
            await txn.execute('ALTER TABLE notes ADD COLUMN user_id TEXT');
            await txn.execute('ALTER TABLE notes ADD COLUMN firestore_id TEXT');
            await txn.execute(
              "ALTER TABLE notes ADD COLUMN sync_status TEXT DEFAULT 'pending'",
            );
          }
          if (oldVersion < 3) {
            await txn.execute(
              'ALTER TABLE notes ADD COLUMN is_pinned INTEGER DEFAULT 0',
            );
          }
          if (oldVersion < 4) {
            // Agregar columna content_hash a notes
            try {
              await txn.execute(
                'ALTER TABLE notes ADD COLUMN content_hash TEXT',
              );
            } catch (e) {
              // Puede fallar si ya existe
            }
            // Crear tabla imported_notes
            await txn.execute('''
              CREATE TABLE IF NOT EXISTS imported_notes(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                content_hash TEXT NOT NULL,
                title TEXT NOT NULL,
                source_user_id TEXT,
                imported_by_user_id TEXT,
                created_note_id INTEGER,
                imported_at TEXT NOT NULL,
                sync_status TEXT DEFAULT 'pending',
                firestore_id TEXT
              )
            ''');
          }
          if (oldVersion < 5) {
            // Crear índices para rendimiento (inline para evitar type mismatch Transaction != Database)
            await txn.execute('CREATE INDEX IF NOT EXISTS idx_notes_user ON notes(user_id)');
            await txn.execute('CREATE INDEX IF NOT EXISTS idx_notes_sync ON notes(sync_status, updated_at)');
            await txn.execute('CREATE INDEX IF NOT EXISTS idx_notes_pinned ON notes(user_id, is_pinned)');
            await txn.execute('CREATE INDEX IF NOT EXISTS idx_notes_hash ON notes(content_hash)');
            await txn.execute('CREATE INDEX IF NOT EXISTS idx_imported_user ON imported_notes(imported_by_user_id)');
          }
        });
      },
    );
  }

  // ========== NOTES (CRUD existente + nuevos) ==========

  Future<int> insert(Note note) async {
    final db = await database;
    return db.insert('notes', note.toMap());
  }

  Future<List<Note>> getNotes() async {
    final db = await database;
    final result = await db.query('notes', orderBy: 'created_at DESC');
    return result.map((e) => Note.fromMap(e)).toList();
  }

  Future<List<Note>> getNotesByUser(String userId) async {
    final db = await database;
    final result = await db.query(
      'notes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return result.map((e) => Note.fromMap(e)).toList();
  }

  Future<int> update(Note note) async {
    final db = await database;
    // Usar toUpdateMap() que EXCLUYE id para no modificar la Primary Key
    return db.update('notes', note.toUpdateMap(), where: 'id=?', whereArgs: [note.id]);
  }

  Future<int> delete(int id, {String? userId}) async {
    final db = await database;
    if (userId != null) {
      return db.delete('notes', where: 'id=? AND user_id=?', whereArgs: [id, userId]);
    }
    return db.delete('notes', where: 'id=?', whereArgs: [id]);
  }

  Future<List<Note>> searchNotes(String query) async {
    final db = await database;
    final result = await db.query(
      'notes',
      where: 'title LIKE ? OR content LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'created_at DESC',
    );
    return result.map((e) => Note.fromMap(e)).toList();
  }

  Future<List<Note>> getPendingNotes() async {
    final db = await database;
    final result = await db.query(
      'notes',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
      orderBy: 'updated_at ASC',
    );
    return result.map((e) => Note.fromMap(e)).toList();
  }

  Future<int> updateSyncStatus(int id, String status, {String? firestoreId}) async {
    final db = await database;
    if (firestoreId != null) {
      return db.update(
        'notes',
        {'sync_status': status, 'firestore_id': firestoreId},
        where: 'id=?',
        whereArgs: [id],
      );
    }
    return db.update('notes', {'sync_status': status}, where: 'id=?', whereArgs: [id]);
  }

  Future<int> clearUserNotes(String userId) async {
    final db = await database;
    return db.delete('notes', where: 'user_id = ?', whereArgs: [userId]);
  }

  Future<int> updateFirestoreId(int id, String firestoreId) async {
    final db = await database;
    return db.update(
      'notes',
      {'firestore_id': firestoreId, 'sync_status': 'synced'},
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<List<Note>> getPinnedNotes() async {
    final db = await database;
    final result = await db.query(
      'notes',
      where: 'is_pinned = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );
    return result.map((e) => Note.fromMap(e)).toList();
  }

  Future<int> togglePinned(int id, bool isPinned) async {
    final db = await database;
    return db.update('notes', {'is_pinned': isPinned ? 1 : 0}, where: 'id=?', whereArgs: [id]);
  }

  /// Busca una nota por content_hash (para evitar duplicados al escanear QR)
  Future<Note?> findNoteByContentHash(String hash) async {
    final db = await database;
    final result = await db.query(
      'notes',
      where: 'content_hash = ?',
      whereArgs: [hash],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Note.fromMap(result.first);
  }

  /// Busca una nota por su ID local (O(1) con índice PK).
  /// Retorna null si no existe.
  Future<Note?> findById(int id) async {
    final db = await database;
    final result = await db.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Note.fromMap(result.first);
  }

  // ========== IMPORTED_NOTES (nueva tabla) ==========

  /// Inserta un registro de nota importada vía QR
  Future<int> insertImportedNote(ImportedNote note) async {
    final db = await database;
    return db.insert('imported_notes', note.toMap());
  }

  /// Obtiene todas las notas importadas
  Future<List<ImportedNote>> getImportedNotes() async {
    final db = await database;
    final result = await db.query('imported_notes', orderBy: 'id DESC');
    return result.map((e) => ImportedNote.fromMap(e)).toList();
  }

  /// Obtiene notas importadas pendientes de sincronizar
  Future<List<ImportedNote>> getPendingImportedNotes() async {
    final db = await database;
    final result = await db.query(
      'imported_notes',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
    );
    return result.map((e) => ImportedNote.fromMap(e)).toList();
  }

  /// Actualiza el estado de sincronización de una nota importada
  Future<int> updateImportedSyncStatus(int id, String status, {String? firestoreId}) async {
    final db = await database;
    if (firestoreId != null) {
      return db.update(
        'imported_notes',
        {'sync_status': status, 'firestore_id': firestoreId},
        where: 'id=?',
        whereArgs: [id],
      );
    }
    return db.update('imported_notes', {'sync_status': status}, where: 'id=?', whereArgs: [id]);
  }

  /// Limpiar imported_notes de un usuario (para resync)
  Future<int> clearImportedNotes(String userId) async {
    final db = await database;
    return db.delete('imported_notes', where: 'imported_by_user_id = ?', whereArgs: [userId]);
  }

  // ========== ÍNDICES SQLite ==========

  /// Crea índices para la tabla notes (idempotente)
  Future<void> _createIndexes(DatabaseExecutor db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_notes_user ON notes(user_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_notes_sync ON notes(sync_status, updated_at)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_notes_pinned ON notes(user_id, is_pinned)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_notes_hash ON notes(content_hash)');
  }

  /// Crea índices para la tabla imported_notes (idempotente)
  Future<void> _createImportedIndexes(DatabaseExecutor db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_imported_user ON imported_notes(imported_by_user_id)');
  }

  // ========== FUTURO: FULL-TEXT SEARCH FTS5 ==========
  // TODO: Cuando la búsqueda LIKE %query% se vuelva lenta,
  //       migrar de `NOTES` a FTS5:
  //
  //  1. Incrementar version: 5 → 6 en _initDB()
  //  2. En onUpgrade(5→6):
  //       CREATE VIRTUAL TABLE notes_fts USING fts5(
  //         title, content,
  //         content='notes', content_rowid='id',
  //         tokenize='porter unicode61'
  //       );
  //       INSERT INTO notes_fts(rowid, title, content)
  //       SELECT id, title, content FROM notes;
  //  3. Triggers AFTER INSERT/UPDATE/DELETE para sincronizar el índice.
  //  4. Reemplazar búsqueda por: WHERE id IN (
  //       SELECT rowid FROM notes_fts WHERE notes_fts MATCH ?
  //     );
  //  5. Beneficio: búsqueda ~100x más rápida + stemming ("corriendo"→"correr").
}

