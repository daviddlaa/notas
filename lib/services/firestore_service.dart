import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/imported_note.dart';
import '../models/note.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final CollectionReference _notesCollection = _firestore.collection(
    'notes',
  );
  // Nueva colección para historial de notas importadas vía QR
  static final CollectionReference _importedCollection = _firestore.collection(
    'imported_notes',
  );

  // Obtener usuario actual
  static User? get currentUser => FirebaseAuth.instance.currentUser;

  // Obtener notes Collection filtradas por usuario
  // NOTA: Retorna null si no hay usuario autenticado (nunca lanza excepción)
  static Query? _getUserNotesQuery() {
    final user = currentUser;
    if (user == null) return null;
    return _notesCollection.where('userId', isEqualTo: user.uid);
  }

  // Máximo de notas a descargar desde Firestore en una sola llamada.
  // Con el índice compuesto userId+createdAt, Firebase cobra 1 lectura por doc.
  // Este límite evita lecturas excesivas y mantiene la sincronización rápida.
  // Si el usuario tiene más notas, se pueden cargar páginas adicionales
  // usando el timestamp de la última nota como cursor.
  static const int _pageSize = 500;

  /// Obtener todas las notas del usuario actual desde Firebase.
  /// Usa paginación opcional: si se pasa [lastCreatedAt], trae notas
  /// creadas antes de ese timestamp (para carga incremental).
  static Future<List<Note>> getNotes({String? lastCreatedAt}) async {
    try {
      var query = _getUserNotesQuery();
      if (query == null) return []; // No hay usuario autenticado

      // Aplicar límite de página
      query = query.limit(_pageSize);

      // Paginación por createdAt descendente (usa el índice compuesto)
      if (lastCreatedAt != null) {
        query = query.where('createdAt', isLessThan: lastCreatedAt);
      }

      final snapshot = await query.get();

      final notes = snapshot.docs.map((doc) {
        return Note.fromFirestoreMap(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
      }).toList();

      // Ordenar por createdAt descendente en el cliente
      notes.sort((a, b) {
        final dateA = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
        final dateB = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
        return dateB.compareTo(dateA);
      });

      return notes;
    } catch (e) {
      debugPrint('⚠️ FirestoreService.getNotes error: $e');
      return [];
    }
  }

  // Guardar una nueva nota en Firebase
  static Future<String?> addNote(Note note) async {
    try {
      final user = currentUser;
      if (user == null) return null;

      final noteWithUser = note.copyWith(
        userId: user.uid,
        syncStatus: 'synced',
      );

      final docRef = await _notesCollection.add(noteWithUser.toFirestoreMap());
      return docRef.id;
    } catch (e) {
      debugPrint('⚠️ FirestoreService.addNote error: $e');
      return null;
    }
  }

  // Actualizar una nota en Firebase
  static Future<bool> updateNote(Note note) async {
    try {
      if (note.firestoreId == null) return false;

      final user = currentUser;
      if (user == null) return false;

      final docRef = _notesCollection.doc(note.firestoreId);
      await docRef.update({
        'title': note.title,
        'content': note.content,
        'updatedAt': DateTime.now().toIso8601String(),
        'userId': user.uid,
        'isPinned': note.isPinned,
        'contentHash': note.contentHash,
      });
      return true;
    } catch (e) {
      debugPrint('⚠️ FirestoreService.updateNote error: $e');
      return false;
    }
  }

  // Eliminar una nota de Firebase
  static Future<bool> deleteNote(String firestoreId) async {
    try {
      final docRef = _notesCollection.doc(firestoreId);
      await docRef.delete();
      return true;
    } catch (e) {
      debugPrint('⚠️ FirestoreService.deleteNote error: $e');
      return false;
    }
  }

  // Buscar notas por título o contenido
  static Future<List<Note>> searchNotes(String query) async {
    try {
      final user = currentUser;
      if (user == null) return [];

      // Firestore no tiene LIKE, filtramos client-side
      final allNotes = await getNotes();
      final lowerQuery = query.toLowerCase();

      return allNotes
          .where(
            (note) =>
                note.title.toLowerCase().contains(lowerQuery) ||
                note.content.toLowerCase().contains(lowerQuery),
          )
          .toList();
    } catch (e) {
      debugPrint('⚠️ FirestoreService.searchNotes error: $e');
      return [];
    }
  }

  // Sincronizar notas locales con Firebase (traer todas las del cloud)
  static Future<List<Note>> syncFromCloud() async {
    try {
      return await getNotes();
    } catch (e) {
      debugPrint('⚠️ FirestoreService.syncFromCloud error: $e');
      return [];
    }
  }

  // ========== IMPORTED NOTES ==========

  // Obtener imported_notes filtradas por usuario (quien escaneó)
  // NOTA: Retorna null si no hay usuario autenticado (nunca lanza excepción)
  static Query? _getUserImportedQuery() {
    final user = currentUser;
    if (user == null) return null;
    return _importedCollection.where('importedByUserId', isEqualTo: user.uid);
  }

  // Guardar una nota importada en Firebase
  static Future<String?> addImportedNote(ImportedNote note) async {
    try {
      final user = currentUser;
      if (user == null) return null;

      final docRef = await _importedCollection.add(note.toFirestoreMap());
      return docRef.id;
    } catch (e) {
      debugPrint('⚠️ FirestoreService.addImportedNote error: $e');
      return null;
    }
  }

  // Obtener todas las imported_notes desde Firebase
  static Future<List<ImportedNote>> getImportedNotes() async {
    try {
      final query = _getUserImportedQuery();
      if (query == null) return []; // No hay usuario autenticado
      final snapshot = await query.get();

      final notes = snapshot.docs.map((doc) {
        return ImportedNote.fromFirestoreMap(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
      }).toList();

      // Ordenar por importedAt descendente
      notes.sort((a, b) {
        final dateA = DateTime.tryParse(a.importedAt) ?? DateTime(1970);
        final dateB = DateTime.tryParse(b.importedAt) ?? DateTime(1970);
        return dateB.compareTo(dateA);
      });

      return notes;
    } catch (e) {
      debugPrint('⚠️ FirestoreService.getImportedNotes error: $e');
      return [];
    }
  }

  // Subir imported_note local a Firebase
  static Future<String?> uploadImportedToCloud(ImportedNote note) async {
    try {
      if (note.firestoreId != null) {
        // Ya existe en Firebase (no actualizamos imported_notes)
        return note.firestoreId;
      } else {
        return await addImportedNote(note);
      }
    } catch (e) {
      debugPrint('⚠️ FirestoreService.uploadImportedToCloud error: $e');
      return null;
    }
  }

  // ========== NOTES (subida) ==========

  // Subir nota local a Firebase
  static Future<String?> uploadToCloud(Note note) async {
    try {
      if (note.firestoreId != null) {
        // Ya existe en Firebase, actualizar
        await updateNote(note);
        return note.firestoreId;
      } else {
        // Nueva nota, crear
        return await addNote(note);
      }
    } catch (e) {
      debugPrint('⚠️ FirestoreService.uploadToCloud error: $e');
      return null;
    }
  }
}
