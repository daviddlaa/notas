/// Modelo que registra una nota recibida vía QR.
/// Permite rastrear quién compartió qué y evitar duplicados.
class ImportedNote {
  int? id; // ID local en SQLite
  String contentHash; // Hash SHA-256 del contenido
  String title; // Título en el momento de importación
  String? sourceUserId; // userId de quien compartió (del QR)
  String? importedByUserId; // userId de quien escaneó (login actual)
  int? createdNoteId; // ID de la nota creada (FK → notes.id)
  String importedAt; // Timestamp ISO 8601
  String syncStatus; // 'local', 'synced', 'pending'
  String? firestoreId; // ID del documento en Firestore

  ImportedNote({
    this.id,
    required this.contentHash,
    required this.title,
    this.sourceUserId,
    this.importedByUserId,
    this.createdNoteId,
    required this.importedAt,
    this.syncStatus = 'pending',
    this.firestoreId,
  });

  // Para SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'content_hash': contentHash,
      'title': title,
      'imported_at': importedAt,
      'sync_status': syncStatus,
    };
    if (id != null) map['id'] = id;
    if (sourceUserId != null) map['source_user_id'] = sourceUserId;
    if (importedByUserId != null) map['imported_by_user_id'] = importedByUserId;
    if (createdNoteId != null) map['created_note_id'] = createdNoteId;
    if (firestoreId != null) map['firestore_id'] = firestoreId;
    return map;
  }

  factory ImportedNote.fromMap(Map<String, dynamic> map) {
    return ImportedNote(
      id: map['id'],
      contentHash: map['content_hash'] ?? '',
      title: map['title'] ?? '',
      sourceUserId: map['source_user_id'],
      importedByUserId: map['imported_by_user_id'],
      createdNoteId: map['created_note_id'],
      importedAt: map['imported_at'] ?? DateTime.now().toIso8601String(),
      syncStatus: map['sync_status'] ?? 'pending',
      firestoreId: map['firestore_id'],
    );
  }

  // Para Firestore
  Map<String, dynamic> toFirestoreMap() {
    return {
      'contentHash': contentHash,
      'title': title,
      'sourceUserId': sourceUserId,
      'importedByUserId': importedByUserId,
      'createdNoteId': createdNoteId,
      'importedAt': importedAt,
    };
  }

  factory ImportedNote.fromFirestoreMap(
    String docId,
    Map<String, dynamic> map,
  ) {
    return ImportedNote(
      contentHash: map['contentHash'] ?? '',
      title: map['title'] ?? '',
      sourceUserId: map['sourceUserId'],
      importedByUserId: map['importedByUserId'],
      createdNoteId: map['createdNoteId'],
      importedAt: map['importedAt'] ?? DateTime.now().toIso8601String(),
      syncStatus: 'synced',
      firestoreId: docId,
    );
  }

  ImportedNote copyWith({
    int? id,
    String? contentHash,
    String? title,
    String? sourceUserId,
    String? importedByUserId,
    int? createdNoteId,
    String? importedAt,
    String? syncStatus,
    String? firestoreId,
  }) {
    return ImportedNote(
      id: id ?? this.id,
      contentHash: contentHash ?? this.contentHash,
      title: title ?? this.title,
      sourceUserId: sourceUserId ?? this.sourceUserId,
      importedByUserId: importedByUserId ?? this.importedByUserId,
      createdNoteId: createdNoteId ?? this.createdNoteId,
      importedAt: importedAt ?? this.importedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      firestoreId: firestoreId ?? this.firestoreId,
    );
  }
}
