class Note {
  int? id;
  String title;
  String content;
  String createdAt;
  String? updatedAt;
  String? userId; // ID del usuario en Firebase (Google UID o email)
  String? firestoreId; // ID del documento en Firestore
  String? syncStatus; // 'local', 'synced', 'pending'
  bool isPinned; // Nota anclada como favorito
  String? contentHash; // Hash SHA-256 del contenido (para evitar duplicados)

  Note({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    this.userId,
    this.firestoreId,
    this.syncStatus,
    this.isPinned = false,
    this.contentHash,
  });

  /// Mapa completo para INSERT (incluye todos los campos)
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'title': title,
      'content': content,
      'created_at': createdAt,
    };
    // Solo agregar id si no es null
    if (id != null) map['id'] = id;
    if (updatedAt != null) map['updated_at'] = updatedAt;
    if (userId != null) map['user_id'] = userId;
    if (firestoreId != null) map['firestore_id'] = firestoreId;
    if (syncStatus != null) map['sync_status'] = syncStatus;
    map['is_pinned'] = isPinned ? 1 : 0;
    if (contentHash != null) map['content_hash'] = contentHash;
    return map;
  }

  /// Mapa para UPDATE (excluye id para no modificar la PK)
  Map<String, dynamic> toUpdateMap() {
    final map = <String, dynamic>{
      'title': title,
      'content': content,
      'created_at': createdAt,
    };
    if (updatedAt != null) map['updated_at'] = updatedAt;
    if (userId != null) map['user_id'] = userId;
    if (firestoreId != null) map['firestore_id'] = firestoreId;
    if (syncStatus != null) map['sync_status'] = syncStatus;
    map['is_pinned'] = isPinned ? 1 : 0;
    if (contentHash != null) map['content_hash'] = contentHash;
    return map;
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'],
      title: map['title'],
      content: map['content'],
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
      userId: map['user_id'],
      firestoreId: map['firestore_id'],
      syncStatus: map['sync_status'],
      isPinned: map['is_pinned'] == 1,
      contentHash: map['content_hash'],
    );
  }

  // Convertir a mapa para Firestore (sin el ID local)
  Map<String, dynamic> toFirestoreMap() {
    return {
      'title': title,
      'content': content,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'userId': userId,
      'isPinned': isPinned,
      'contentHash': contentHash,
    };
  }

  // Crear desde documento de Firestore
  factory Note.fromFirestoreMap(String docId, Map<String, dynamic> map) {
    return Note(
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      createdAt: map['createdAt'] ?? DateTime.now().toIso8601String(),
      updatedAt: map['updatedAt'],
      userId: map['userId'],
      firestoreId: docId,
      syncStatus: 'synced',
      isPinned: map['isPinned'] ?? false,
      contentHash: map['contentHash'],
    );
  }

  // Crear copia con cambios
  Note copyWith({
    int? id,
    String? title,
    String? content,
    String? createdAt,
    String? updatedAt,
    String? userId,
    String? firestoreId,
    String? syncStatus,
    bool? isPinned,
    String? contentHash,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
      firestoreId: firestoreId ?? this.firestoreId,
      syncStatus: syncStatus ?? this.syncStatus,
      isPinned: isPinned ?? this.isPinned,
      contentHash: contentHash ?? this.contentHash,
    );
  }
}
