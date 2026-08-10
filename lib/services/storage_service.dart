import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../database/database_helper.dart';
import '../models/imported_note.dart';
import '../models/note.dart';
import 'firestore_service.dart';

// =============================================================================
// SyncLogger: Sistema centralizado de logging para Sync Engine
// =============================================================================
class SyncLogger {
  SyncLogger._(); // Prevenir instanciación

  static const String _tag = 'SYNC';

  /// Log informativo
  static void info(String message) {
    debugPrint('📘 [$_tag] $message');
  }

  /// Log de advertencia (no crítico, pero debe ser monitoreado)
  static void warn(String message) {
    debugPrint('⚠️ [$_tag] $message');
  }

  /// Log de error con operación específica y stacktrace opcional
  static void error(String operation, dynamic error, [StackTrace? stack]) {
    debugPrint('🔴 [$_tag] Error en [$operation]: $error');
    if (stack != null) {
      debugPrint('   └─ Stack: ${stack.toString().split('\n').take(4).join('\n       ')}');
    }
  }
}

class StorageService {
  static final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ===== PROTECCIÓN DE REENTRANCIA =====
  static bool _syncInProgress = false;
  static bool _pendingSyncInProgress = false;

  // Obtener usuario actual
  static User? get currentUser => FirebaseAuth.instance.currentUser;

  // ========== LOGGING HELPERS ==========
  static void info(String message) => SyncLogger.info(message);
  static void warn(String message) => SyncLogger.warn(message);
  static void error(String operation, dynamic err, [StackTrace? stack]) =>
      SyncLogger.error(operation, err, stack);

  // ========== OPERACIONES LOCALES (SQLite) ==========

  // Obtener notas locales del usuario actual
  static Future<List<Note>> getNotes() async {
    final user = currentUser;
    if (user == null) {
      return await _dbHelper.getNotes();
    }
    return await _dbHelper.getNotesByUser(user.uid);
  }

  // Agregar nota (guarda en SQLite Y Firebase) - devuelve la nota completa
  static Future<Note> addNote(Note note) async {
    final user = currentUser;

    // 1. Guardar en SQLite primero (siempre disponible) - INSTANTÁNEO
    final noteWithUser = note.copyWith(
      userId: user?.uid,
      syncStatus: 'pending',
    );
    final localId = await _dbHelper.insert(noteWithUser);

    // Crear nota con ID
    final noteWithId = noteWithUser.copyWith(id: localId);

    // 2. Sincronizar con Firebase EN BACKGROUND (sin await)
    if (user != null) {
      _syncNoteToCloudBackground(noteWithId);
    }

    return noteWithId;
  }

  // Sincronizar nota a Firebase en background (sin esperar)
  static Future<void> _syncNoteToCloudBackground(Note note) async {
    try {
      final firestoreId = await FirestoreService.uploadToCloud(note);

      if (firestoreId != null && note.id != null) {
        await _dbHelper.updateFirestoreId(note.id!, firestoreId);
        info('Nota "${note.title}" sincronizada a Firebase (firestoreId=$firestoreId)');
      }
    } catch (e) {
      warn('_syncNoteToCloudBackground error: $e');
    }
  }

  // Actualizar nota
  static Future<int> updateNote(Note note) async {
    final user = currentUser;
    final noteWithUser = note.copyWith(
      userId: user?.uid,
      syncStatus: 'pending',
    );

    // 1. Actualizar en SQLite
    final result = await _dbHelper.update(noteWithUser);

    // 2. Sincronizar con Firebase EN BACKGROUND
    if (user != null && note.firestoreId != null) {
      _updateNoteToCloudBackground(noteWithUser);
    }

    return result;
  }

  // Actualizar nota en background
  static Future<void> _updateNoteToCloudBackground(Note note) async {
    try {
      final success = await FirestoreService.updateNote(note);
      if (success) {
        await _dbHelper.updateFirestoreId(note.id!, note.firestoreId!);
        info('Nota "${note.title}" actualizada en Firebase');
      }
    } catch (e) {
      warn('_updateNoteToCloudBackground error: $e');
    }
  }

  // Eliminar nota (optimizada v2.1: usa findById en lugar de cargar todas)
  static Future<int> deleteNote(int id) async {
    final user = currentUser;

    // Buscar la nota por ID directamente (O(1) con PK index)
    final note = await _dbHelper.findById(id);

    if (note == null) return 0; // No encontrada

    // Verificar que la nota pertenece al usuario actual
    if (user != null && note.userId != null && note.userId != user.uid) {
      warn('Intento de eliminar nota de otro usuario: id=$id, userId=${note.userId}');
      return 0;
    }

    // 1. Eliminar de SQLite (con verificación de userId si hay sesión)
    final result = await _dbHelper.delete(
      id,
      userId: user?.uid,
    );

    if (result == 0) return 0; // No se eliminó nada

    // 2. Eliminar de Firebase si existe
    if (user != null && note.firestoreId != null) {
      try {
        await FirestoreService.deleteNote(note.firestoreId!);
        info('Nota eliminada de Firebase (firestoreId=${note.firestoreId})');
      } catch (e) {
        warn('Error eliminando de Firebase: $e (la nota local ya fue eliminada)');
      }
    }

    return result;
  }

  // Buscar notas
  static Future<List<Note>> searchNotes(String query) async {
    final user = currentUser;
    if (user == null) {
      return await _dbHelper.searchNotes(query);
    }

    final allNotes = await _dbHelper.getNotesByUser(user.uid);
    final lowerQuery = query.toLowerCase();

    return allNotes
        .where(
          (note) =>
              note.title.toLowerCase().contains(lowerQuery) ||
              note.content.toLowerCase().contains(lowerQuery),
        )
        .toList();
  }

  // ========== QR IMPORT ==========

  /// Busca si ya existe una nota con el mismo content_hash (para evitar duplicados)
  static Future<Note?> findExistingByHash(String hash) async {
    return await _dbHelper.findNoteByContentHash(hash);
  }

  /// Importa una nota recibida vía QR.
  /// Crea la nota localmente + registra en imported_notes + sincroniza a Firebase.
  /// Retorna la nota creada, o null si ya existe (duplicado).
  static Future<Note?> importNoteFromQr({
    required String title,
    required String content,
    required String contentHash,
    String? sourceUserId,
  }) async {
    final user = currentUser;
    final now = DateTime.now().toIso8601String();

    // 1. Crear la nota con contentHash
    final newNote = Note(
      title: title,
      content: content,
      createdAt: now,
      userId: user?.uid,
      syncStatus: 'pending',
      contentHash: contentHash,
    );

    final localId = await _dbHelper.insert(newNote);
    final savedNote = newNote.copyWith(id: localId);

    // 2. Registrar la importación
    final importedNote = ImportedNote(
      contentHash: contentHash,
      title: title,
      sourceUserId: sourceUserId,
      importedByUserId: user?.uid,
      createdNoteId: localId,
      importedAt: now,
      syncStatus: 'pending',
    );

    final importedLocalId = await _dbHelper.insertImportedNote(importedNote);
    final savedImported = importedNote.copyWith(id: importedLocalId);

    // 3. Sincronizar con Firebase en background
    if (user != null) {
      _syncNoteToCloudBackground(savedNote);
      _syncImportedNoteToCloudBackground(savedImported);
    }

    return savedNote;
  }

  // Sincronizar imported_note a Firebase en background
  static Future<void> _syncImportedNoteToCloudBackground(
    ImportedNote note,
  ) async {
    try {
      final firestoreId =
          await FirestoreService.uploadImportedToCloud(note);

      if (firestoreId != null && note.id != null) {
        await _dbHelper.updateImportedSyncStatus(
          note.id!,
          'synced',
          firestoreId: firestoreId,
        );
      }
    } catch (e) {
      warn('_syncImportedNoteToCloudBackground error: $e');
    }
  }

  // ========== SINCRONIZACIÓN ==========

  // Sincronizar desde Firebase (merge no destructivo - preserva notas offline)
  static Future<void> syncFromCloud() async {
    // --- Protección de reentrancia ---
    if (_syncInProgress) {
      info('syncFromCloud ya en progreso, nueva llamada ignorada');
      return;
    }

    final user = currentUser;
    if (user == null) return;

    _syncInProgress = true;
    info('Iniciando syncFromCloud para usuario ${user.uid}');

    try {
      // 1. Obtener notas de Firebase
      final cloudNotes = await FirestoreService.syncFromCloud();
      info('${cloudNotes.length} notas obtenidas de Firebase');

      // 2. Obtener notas locales actuales del usuario
      final localNotes = await _dbHelper.getNotesByUser(user.uid);

      // 3. Construir mapa de notas locales por firestoreId
      final localByFirestoreId = <String, Note>{};
      final localPendingOffline = <Note>[]; // Notas sin firestoreId (offline)
      for (final note in localNotes) {
        if (note.firestoreId != null) {
          localByFirestoreId[note.firestoreId!] = note;
        } else {
          localPendingOffline.add(note);
        }
      }

      // 4. Merge: actualizar existentes, insertar nuevas desde cloud
      int mergedCount = 0;
      int insertedCount = 0;
      int conflictCount = 0;

      for (final cloudNote in cloudNotes) {
        if (cloudNote.firestoreId != null &&
            localByFirestoreId.containsKey(cloudNote.firestoreId)) {
          // Ya existe localmente → verificar cuál es más reciente
          final localNote = localByFirestoreId[cloudNote.firestoreId]!;
          final localUpdated = DateTime.tryParse(localNote.updatedAt ?? '');
          final cloudUpdated = DateTime.tryParse(cloudNote.updatedAt ?? '');

          final cloudIsNewer = cloudUpdated != null &&
              (localUpdated == null || cloudUpdated.isAfter(localUpdated));

          if (cloudIsNewer) {
            // Cloud es más reciente → actualizar, preservando isPinned
            await _dbHelper.update(cloudNote.copyWith(
              id: localNote.id,
              isPinned: localNote.isPinned,
              syncStatus: 'synced',
            ));
            mergedCount++;
          } else if (localUpdated != null && cloudUpdated != null &&
                     localUpdated.isAfter(cloudUpdated)) {
            // Conflicto: local es más reciente que cloud → se preserva local.
            // Esto significa que cloud tenía cambios que se descartan.
            conflictCount++;
            warn('Conflicto multi-dispositivo: "${cloudNote.title}" '
                '(local: $localUpdated vs cloud: $cloudUpdated, preservando local)');
          }
          // Si local es más reciente o igual → no hacer nada (preservar local)
        } else if (cloudNote.firestoreId != null) {
          // No existe localmente → verificar duplicado por contentHash
          final existingByHash = cloudNote.contentHash != null
              ? await _dbHelper.findNoteByContentHash(cloudNote.contentHash!)
              : null;
          if (existingByHash == null) {
            await _dbHelper.insert(cloudNote.copyWith(
              id: null,
              syncStatus: 'synced',
            ));
            insertedCount++;
          } else {
            info('Nota duplicada detectada por contentHash, ignorando: "${cloudNote.title}"');
          }
        }
      }

      // 5. Notas locales sin firestoreId (offline/pendientes) se preservan intactas
      info('Merge completado: $mergedCount actualizadas, $insertedCount insertadas, '
          '${localPendingOffline.length} notas offline preservadas'
          '${conflictCount > 0 ? ', $conflictCount conflictos detectados' : ''}');

      // 6. También sincronizar imported_notes desde Firebase
      final cloudImported = await FirestoreService.getImportedNotes();
      final localImported = await _dbHelper.getImportedNotes();

      final localImportedByFirestoreId = <String, ImportedNote>{};
      for (final note in localImported) {
        if (note.firestoreId != null) {
          localImportedByFirestoreId[note.firestoreId!] = note;
        }
      }

      int importedInserted = 0;
      for (final cloudNote in cloudImported) {
        if (cloudNote.firestoreId != null &&
            !localImportedByFirestoreId.containsKey(cloudNote.firestoreId)) {
          await _dbHelper.insertImportedNote(cloudNote.copyWith(
            id: null,
            syncStatus: 'synced',
          ));
          importedInserted++;
        }
      }
      if (importedInserted > 0) {
        info('$importedInserted imported_notes sincronizadas desde Firebase');
      }
    } catch (e, stack) {
      error('syncFromCloud', e, stack);
    } finally {
      _syncInProgress = false;
      info('syncFromCloud finalizado');
    }
  }

  // Subir notas pendientes a Firebase
  static Future<void> syncPendingNotes() async {
    // --- Protección de reentrancia para timer ---
    if (_pendingSyncInProgress) {
      return;
    }

    final user = currentUser;
    if (user == null) return;

    _pendingSyncInProgress = true;
    info('Iniciando syncPendingNotes');

    try {
      // 1. Sincronizar notas pendientes (en orden: más antiguas primero)
      final pendingNotes = await _dbHelper.getPendingNotes();
      info('${pendingNotes.length} notas pendientes por sincronizar');

      int syncedCount = 0;
      for (final note in pendingNotes) {
        final success = await _syncNoteToCloud(note);
        if (success) syncedCount++;
      }

      // 2. Sincronizar imported_notes pendientes
      final pendingImported = await _dbHelper.getPendingImportedNotes();
      int importedSyncedCount = 0;
      for (final note in pendingImported) {
        final success = await _syncImportedNoteToCloud(note);
        if (success) importedSyncedCount++;
      }

      info('syncPendingNotes completado: $syncedCount notas, $importedSyncedCount imported');
    } catch (e, stack) {
      error('syncPendingNotes', e, stack);
    } finally {
      _pendingSyncInProgress = false;
    }
  }

  // Sincronizar nota individual a Firebase. Retorna true si fue exitoso.
  static Future<bool> _syncNoteToCloud(Note note) async {
    try {
      final firestoreId = await FirestoreService.uploadToCloud(note);
      if (firestoreId != null && note.id != null) {
        await _dbHelper.updateFirestoreId(note.id!, firestoreId);
        return true;
      }
      return false;
    } catch (e) {
      warn('_syncNoteToCloud error (nota ${note.id}): $e');
      return false;
    }
  }

  // Sincronizar imported_note individual a Firebase. Retorna true si fue exitoso.
  static Future<bool> _syncImportedNoteToCloud(ImportedNote note) async {
    try {
      final firestoreId =
          await FirestoreService.uploadImportedToCloud(note);
      if (firestoreId != null && note.id != null) {
        await _dbHelper.updateImportedSyncStatus(
          note.id!,
          'synced',
          firestoreId: firestoreId,
        );
        return true;
      }
      return false;
    } catch (e) {
      warn('_syncImportedNoteToCloud error (imported ${note.id}): $e');
      return false;
    }
  }

  // ========== UTILIDADES ==========

  // Obtener siguiente número de nota
  static Future<int> getNextNoteNumber() async {
    final notes = await getNotes();
    int maxNumber = 0;

    for (final note in notes) {
      if (note.title.startsWith('NOTA') && note.title.length >= 7) {
        final suffix = note.title.substring(4);
        final number = int.tryParse(suffix);
        if (number != null && number > maxNumber) {
          maxNumber = number;
        }
      }
    }

    return maxNumber + 1;
  }

  // Forzar sincronización completa
  static Future<void> forceFullSync() async {
    final user = currentUser;
    if (user == null) return;

    info('Iniciando forceFullSync');
    await syncPendingNotes();
    await syncFromCloud();
    info('forceFullSync completado');
  }

  // ========== NOTAS ANCLADAS (FAVORITOS) ==========

  static Future<List<Note>> getPinnedNotes() async {
    final user = currentUser;
    if (user == null) {
      return await _dbHelper.getPinnedNotes();
    }
    final allNotes = await _dbHelper.getNotesByUser(user.uid);
    return allNotes.where((note) => note.isPinned).toList();
  }

  static Future<void> togglePinned(Note note) async {
    if (note.id == null) return;

    final newPinnedState = !note.isPinned;

    await _dbHelper.togglePinned(note.id!, newPinnedState);

    final updatedNote = note.copyWith(
      isPinned: newPinnedState,
      syncStatus: 'pending',
      updatedAt: DateTime.now().toIso8601String(),
    );

    if (currentUser != null && note.firestoreId != null) {
      _updateNoteToCloudBackground(updatedNote);
    }

    info('Nota "${note.title}" ${newPinnedState ? 'anclada' : 'desanclada'}');
  }
}
