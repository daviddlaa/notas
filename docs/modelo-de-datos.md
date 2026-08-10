# Modelo de Datos

## Modelo Note

```dart
class Note {
  int? id;                    // SQLite auto-increment (clave primaria local)
  String title;               // Título (ej: "NOTA001")
  String content;             // Contenido del texto
  String createdAt;           // ISO 8601 timestamp (creación)
  String? updatedAt;          // ISO 8601 timestamp (última modificación)
  String? userId;             // Firebase Auth UID (propietario)
  String? firestoreId;        // Document ID en Firestore (para sincronización)
  String? syncStatus;         // Estado de sincronización: 'local' | 'synced' | 'pending'
  bool isPinned;              // Anclado como favorito (default: false)
}
```

### Constructor

```dart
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
});
```

### Métodos principales

| Método | Propósito |
|---|---|
| `toMap()` | Convertir a mapa para SQLite (incluye solo campos no nulos) |
| `fromMap()` | Crear Note desde mapa de SQLite |
| `toFirestoreMap()` | Convertir a mapa para Firestore (sin id local) |
| `fromFirestoreMap()` | Crear Note desde documento Firestore |
| `copyWith()` | Crear copia con campos opcionales modificados |

---

## Esquema SQLite

### Tabla: `notes`

```sql
CREATE TABLE notes(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT,
  user_id TEXT,
  firestore_id TEXT,
  sync_status TEXT DEFAULT 'pending',
  is_pinned INTEGER DEFAULT 0
);
```

### Operaciones disponibles

| Método en DatabaseHelper | SQL generado |
|---|---|
| `insert(note)` | `INSERT INTO notes ...` |
| `getNotes()` | `SELECT * FROM notes ORDER BY id DESC` |
| `getNotesByUser(userId)` | `SELECT * FROM notes WHERE user_id = ? ORDER BY id DESC` |
| `update(note)` | `UPDATE notes SET ... WHERE id = ?` |
| `delete(id)` | `DELETE FROM notes WHERE id = ?` |
| `searchNotes(query)` | `SELECT * FROM notes WHERE title LIKE ? OR content LIKE ? ORDER BY id DESC` |
| `getPendingNotes()` | `SELECT * FROM notes WHERE sync_status = 'pending'` |
| `getPinnedNotes()` | `SELECT * FROM notes WHERE is_pinned = 1 ORDER BY id DESC` |
| `togglePinned(id, isPinned)` | `UPDATE notes SET is_pinned = ? WHERE id = ?` |
| `clearUserNotes(userId)` | `DELETE FROM notes WHERE user_id = ?` |

---

## Firestore

### Colección: `notes`

Estructura del documento:

```json
{
  "title": "NOTA001",
  "content": "Texto de la nota...",
  "createdAt": "2026-07-06T10:30:00.000",
  "updatedAt": "2026-07-06T11:00:00.000",
  "userId": "firebase-auth-uid-123",
  "isPinned": false
}
```

### Consultas

- Todas las consultas filtran por `userId` para seguridad
- No se usan índices compuestos (se evitan para simplificar)
- El ordenamiento por fecha se hace **en el cliente**:

```dart
notes.sort((a, b) {
  final dateA = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
  final dateB = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
  return dateB.compareTo(dateA);
});
```

### Búsqueda

Firestore **no soporta LIKE**. La búsqueda se hace en el cliente descargando todas las notas y filtrando:

```dart
return allNotes.where((note) =>
  note.title.toLowerCase().contains(lowerQuery) ||
  note.content.toLowerCase().contains(lowerQuery)
).toList();
```

---

## Migraciones de Base de Datos

| Versión | Cambio | Fecha aprox. |
|---|---|---|
| 1 | Creación inicial de tabla `notes` | — |
| 2 | Agregar `user_id`, `firestore_id`, `sync_status` | — |
| 3 | Agregar `is_pinned` (INTEGER DEFAULT 0) | — |

### Código de migración

```dart
onUpgrade: (db, oldVersion, newVersion) async {
  if (oldVersion < 2) {
    await db.execute('ALTER TABLE notes ADD COLUMN user_id TEXT');
    await db.execute('ALTER TABLE notes ADD COLUMN firestore_id TEXT');
    await db.execute(
      "ALTER TABLE notes ADD COLUMN sync_status TEXT DEFAULT 'pending'",
    );
  }
  if (oldVersion < 3) {
    await db.execute(
      'ALTER TABLE notes ADD COLUMN is_pinned INTEGER DEFAULT 0',
    );
  }
},
```

---

## Mapeo de Campos

| Note (Dart) | SQLite | Firestore |
|---|---|---|
| `id` | `id` | — |
| `title` | `title` | `title` |
| `content` | `content` | `content` |
| `createdAt` | `created_at` | `createdAt` |
| `updatedAt` | `updated_at` | `updatedAt` |
| `userId` | `user_id` | `userId` |
| `firestoreId` | `firestore_id` | Document ID |
| `syncStatus` | `sync_status` | — |
| `isPinned` | `is_pinned` (0/1) | `isPinned` (bool) |
