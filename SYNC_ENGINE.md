# ⚙️ SYNC ENGINE — Motor de Sincronización SQLite ↔ Firestore

> **Documento de arquitectura:** Reglas y contratos del motor de sincronización.
> **Propósito:** Que futuras modificaciones no introduzcan regresiones en el sistema Offline First.
> **Versión:** 2.0 — Sync Engine 2.0 (todas las incidencias resueltas)
> **App:** Mis Apuntes
> **Estado:** ✅ Producción — Implementación completa y auditada

---

## 📋 PRINCIPIOS RECTORES

Estas reglas son vinculantes. Cualquier modificación al sistema de sincronización debe respetarlas.

| # | Principio | Descripción |
|---|---|---|
| 1 | **SQLite es la fuente de verdad** | Toda operación de escritura se ejecuta primero en SQLite. Firestore nunca es la fuente de datos primaria. |
| 2 | **Firestore sincroniza, no almacena** | Firestore es un mecanismo de sincronización entre dispositivos. No debe usarse como almacenamiento principal ni como cache de lectura. |
| 3 | **Offline First obligatorio** | La aplicación debe funcionar al 100% sin conexión a Internet. Firebase nunca debe bloquear la UI. |
| 4 | **Firebase nunca bloquea la UI** | Toda operación contra Firestore debe ejecutarse en segundo plano (fire-and-forget con manejo de errores). |
| 5 | **Sincronización idempotente** | Ejecutar `syncFromCloud()` o `syncPendingNotes()` múltiples veces debe producir el mismo resultado. |
| 6 | **Merge no destructivo** | `syncFromCloud()` nunca debe borrar datos locales sin verificar que existen en Firestore. |
| 7 | **Preservar datos locales** | Las notas con `firestoreId == null` (offline) nunca deben ser eliminadas por una sincronización. |
| 8 | **Comparación por updatedAt** | En conflictos, gana la versión con `updatedAt` más reciente. `isPinned` local se preserva. |
| 9 | **Sin gestores de estado** | No usar Provider, Riverpod, Bloc, GetX ni Redux. El estado se maneja con `StatefulWidget` + `setState()`. |
| 10 | **Sin nuevas dependencias** | No agregar paquetes sin justificación técnica aprobada. |

---

## 🏗️ ARQUITECTURA

### Capas

```
┌─────────────────────────────────────────────┐
│               UI LAYER                       │
│  HomePage, NoteEditorPage, NoteReaderPage    │
│  Estado: StatefulWidget + setState()         │
├─────────────────────────────────────────────┤
│            SERVICE LAYER                     │
│  StorageService (orquestador)               │
│  ├── SyncLogger (logging centralizado)       │
│  ├── Operaciones locales (SQLite)            │
│  └── Sincronización (Firestore)              │
├─────────────────────────────────────────────┤
│            DATA LAYER                        │
│  DatabaseHelper (SQLite via sqflite)         │
│  │  ├── v5: Índices + transacciones          │
│  │  └── toUpdateMap() sin PK en UPDATE       │
│  FirestoreService (Firebase Firestore)       │
│     └── contentHash sincronizado             │
├─────────────────────────────────────────────┤
│            MODELS                            │
│  Note, ImportedNote                          │
│  └── toUpdateMap() (excluye id)              │
└─────────────────────────────────────────────┘
```

### Flujo de escritura (Offline First)

```
1. UI llama a StorageService.addNote() / updateNote() / deleteNote()
2. StorageService escribe en SQLite (instantáneo, siempre disponible)
3. StorageService retorna a la UI (el usuario ve el resultado inmediatamente)
4. StorageService dispara sincronización a Firestore en BACKGROUND
   → _syncNoteToCloudBackground() / _updateNoteToCloudBackground()
   → Sin await, no bloquea la UI
```

### Flujo de lectura

```
1. UI llama a StorageService.getNotes()
2. StorageService consulta SQLite (nunca Firestore para lecturas de UI)
3. Retorna datos inmediatamente
```

---

## 📦 MODELO DE DATOS

### Note (SQLite)

| Columna | Tipo | Descripción |
|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | ID local único por dispositivo |
| `title` | TEXT NOT NULL | Título de la nota |
| `content` | TEXT NOT NULL | Contenido de la nota |
| `created_at` | TEXT NOT NULL | ISO 8601 timestamp de creación |
| `updated_at` | TEXT | ISO 8601 timestamp de última modificación |
| `user_id` | TEXT | UID del usuario en Firebase Auth |
| `firestore_id` | TEXT | ID del documento en Firestore (null si offline) |
| `sync_status` | TEXT DEFAULT 'pending' | `pending`, `synced` |
| `is_pinned` | INTEGER DEFAULT 0 | 0 = no, 1 = sí |
| `content_hash` | TEXT | SHA-256 del contenido para dedup |

### Note (Firestore)

| Campo | Tipo | Descripción |
|---|---|---|
| `title` | string | Título |
| `content` | string | Contenido |
| `createdAt` | string | ISO 8601 |
| `updatedAt` | string | ISO 8601 |
| `userId` | string | UID del propietario |
| `isPinned` | boolean | Estado de anclado |
| `contentHash` | string | SHA-256 del contenido |

### ImportedNote

| SQLite | Firestore | Descripción |
|---|---|---|
| `id` | — | ID local |
| `content_hash` | `contentHash` | Hash del contenido |
| `title` | `title` | Título |
| `source_user_id` | `sourceUserId` | UID de quien compartió |
| `imported_by_user_id` | `importedByUserId` | UID de quien escaneó |
| `created_note_id` | `createdNoteId` | ID local de la nota creada |
| `imported_at` | `importedAt` | Timestamp ISO 8601 |
| `sync_status` | — | pending / synced |
| `firestore_id` | — | ID del documento Firestore |

---

## 🔄 REGLAS DEL MOTOR DE SINCRONIZACIÓN

### Regla 1: addNote()

```
1. UI → StorageService.addNote(note)
2. StorageService:
   a. noteWithUser = note.copyWith(userId, syncStatus='pending')
   b. localId = DatabaseHelper.insert(noteWithUser)  ← SQLite
   c. noteWithId = noteWithUser.copyWith(id: localId)
   d. IF user != null:
        _syncNoteToCloudBackground(noteWithId)  ← Fire & forget
   e. RETURN noteWithId
```

**Contrato:**
- La nota siempre se guarda en SQLite primero ✅
- Firestore se actualiza en background ✅
- El ID local se genera por SQLite ✅
- El `firestoreId` se asigna después del background sync ✅

### Regla 2: updateNote()

```
1. UI → StorageService.updateNote(note)
2. StorageService:
   a. noteWithUser = note.copyWith(userId, syncStatus='pending')
   b. DatabaseHelper.update(noteWithUser)  ← SQLite con toUpdateMap (sin id)
   c. IF user != null AND note.firestoreId != null:
        _updateNoteToCloudBackground(noteWithUser)  ← Fire & forget
   d. RETURN result
```

**Contrato:**
- SQLite se actualiza primero ✅
- `update()` usa `toUpdateMap()` que **excluye `id`** (no modifica PK) ✅
- Firestore se actualiza en background SOLO si ya existe en cloud ✅
- El `syncStatus` se marca como `pending` hasta confirmación ✅

### Regla 3: deleteNote()

```
1. UI → StorageService.deleteNote(id)
2. StorageService:
   a. Verifica que la nota existe y pertenece al usuario actual
   b. DatabaseHelper.delete(id, userId: user.uid)  ← Filtra por userId
   c. IF user != null AND note.firestoreId != null:
        await FirestoreService.deleteNote(note.firestoreId!)  ← CON await
   d. RETURN result
```

**Contrato:**
- **Filtra por `userId`** en la eliminación SQLite (no elimina notas ajenas) ✅
- **`await` en Firestore delete** (espera confirmación) ✅
- Retorna 0 si la nota no pertenece al usuario ✅
- Los errores de Firebase no impiden la eliminación local ✅

### Regla 4: syncFromCloud() — Merge no destructivo (v2.0)

```
1. VERIFICAR reentrancia: si _syncInProgress == true → RETURN
2. _syncInProgress = true
3. Obtener notas de Firestore: cloudNotes
4. Obtener notas locales: localNotes
5. Separar locales en: con firestoreId (mapa) + sin firestoreId (offline)
6. PARA CADA cloudNote:
   a. SI existe localmente por firestoreId:
        comparar updatedAt
        SI cloud es más reciente: UPDATE preservando isPinned
        SI local es más reciente: NO HACER NADA
   b. SI NO existe localmente:
        Verificar duplicado por contentHash
        SI no es duplicado: INSERT
   c. Notas offline (sin firestoreId) → SE PRESERVAN intactas
7. SINCRONIZAR imported_notes (mismo patrón de merge)
8. _syncInProgress = false
```

**Contrato:**
- **Protección de reentrancia**: `_syncInProgress` evita ejecuciones paralelas ✅
- Nunca borra notas locales (no usa `clearUserNotes()`) ✅
- Preserva `isPinned` local ✅
- Preserva notas offline (`firestoreId == null`) ✅
- **Detección de duplicados por `contentHash`** en nuevas notas cloud ✅
- Es idempotente ✅
- No re-asigna IDs locales existentes ✅
- **Logging estructurado** con contadores de merge ✅

### Regla 5: syncPendingNotes()

```
1. pendingNotes = DatabaseHelper.getPendingNotes()  ← ORDER BY updated_at ASC
2. PARA CADA note:
   a. firestoreId = FirestoreService.uploadToCloud(note)
   b. IF firestoreId != null AND note.id != null:
        DatabaseHelper.updateFirestoreId(note.id, firestoreId)
```

**Contrato:**
- **ORDER BY `updated_at ASC`** explícito (más antiguas primero) ✅
- Sube notas marcadas como `pending` a Firestore ✅
- Actualiza el `firestoreId` y marca como `synced` ✅
- Las notas sin `firestoreId` se crean en Firestore (addNote) ✅
- Las notas con `firestoreId` se actualizan en Firestore (updateNote) ✅
- **Retorna contadores** de cuántas se sincronizaron ✅

### Regla 6: togglePinned()

```
1. DatabaseHelper.togglePinned(id, newPinnedState)  ← SQLite
2. updatedNote = note.copyWith(isPinned, syncStatus='pending', updatedAt=now)
3. IF firestoreId != null:
     _updateNoteToCloudBackground(updatedNote)
```

**Contrato:**
- SQLite se actualiza instantáneamente ✅
- El `updatedAt` se actualiza para tracking de conflictos ✅
- Firestore se actualiza en background ✅
- `isPinned` se envía explícitamente a Firestore ✅

### Regla 7: Timer de sincronización periódica (NUEVO v2.0)

```
1. main.dart inicia Timer.periodic(60s)
2. CADA 60 segundos:
   a. Verificar si hay usuario autenticado
   b. Ejecutar StorageService.syncPendingNotes()
   c. Los errores se manejan internamente (nunca rompen la UI)
```

**Contrato:**
- No usa paquetes externos (solo `dart:async` Timer) ✅
- Solo ejecuta si hay usuario autenticado ✅
- No bloquea la UI (Timer no es await en el main thread) ✅
- No interfiere con sincronizaciones manuales ✅

---

## ⚡ ÍNDICES

### SQLite — Implementados (migración v5)

La migración v5 crea estos índices en instalaciones existentes y nuevas:

```sql
-- Índice para filtrar por usuario (consulta principal: getNotesByUser)
CREATE INDEX IF NOT EXISTS idx_notes_user ON notes(user_id);

-- Índice para sincronización (getPendingNotes)
CREATE INDEX IF NOT EXISTS idx_notes_sync ON notes(sync_status, updated_at);

-- Índice para favoritos (getPinnedNotes + filtro por usuario)
CREATE INDEX IF NOT EXISTS idx_notes_pinned ON notes(user_id, is_pinned);

-- Índice para búsqueda por hash (findNoteByContentHash)
CREATE INDEX IF NOT EXISTS idx_notes_hash ON notes(content_hash);

-- Índice para imported_notes
CREATE INDEX IF NOT EXISTS idx_imported_user ON imported_notes(imported_by_user_id);
```

**Características:**
- Idempotentes: usan `IF NOT EXISTS` ✅
- Creados en `onCreate` (instalaciones nuevas) y `onUpgrade` (migraciones) ✅
- Migraciones envueltas en `db.transaction()` (atómicas) ✅
- No requieren migración de datos ✅

### Firestore — Ya desplegados

```json
{
  "indexes": [
    {
      "collectionGroup": "notes",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "imported_notes",
      "fields": [
        { "fieldPath": "importedByUserId", "order": "ASCENDING" },
        { "fieldPath": "importedAt", "order": "DESCENDING" }
      ]
    }
  ]
}
```

---

## 🔒 SEGURIDAD

### Reglas Firestore (desplegadas en `notas-app-new`)

| Colección | Operación | Regla |
|---|---|---|
| `notes` | read | `auth.uid == resource.data.userId` |
| `notes` | create | `auth.uid == request.resource.data.userId` |
| `notes` | update | `auth.uid == resource.data.userId` |
| `notes` | delete | `auth.uid == resource.data.userId` |
| `imported_notes` | read | `auth.uid == resource.data.importedByUserId` |
| `imported_notes` | create | `auth.uid == request.resource.data.importedByUserId` |
| `imported_notes` | update/delete | `false` (inmutable) |
| Cualquier otra | all | `false` (denegado) |

---

## 🔧 MEJORAS IMPLEMENTADAS (SYNC ENGINE 2.0)

| # | Área | Cambio | Archivo | Líneas |
|---|---|---|---|---|
| 1 | **deleteNote() seguro** | Filtra por userId, await en Firebase delete, verifica propiedad | `storage_service.dart` | ~15 |
| 2 | **UPDATE sin PK** | `toUpdateMap()` excluye `id`, `DatabaseHelper.update()` lo usa | `note.dart`, `database_helper.dart` | ~20 |
| 3 | **Protección reentrancia** | Flag `_syncInProgress` en syncFromCloud() | `storage_service.dart` | ~5 |
| 4 | **contentHash sincronizado** | Agregado a `FirestoreService.updateNote()` | `firestore_service.dart` | 1 |
| 5 | **Timer periódico** | Timer.periodic(60s) para sync automático | `main.dart` | ~15 |
| 6 | **SyncLogger** | Sistema centralizado con info/warn/error + stacktrace | `storage_service.dart` | ~25 |
| 7 | **Índices SQLite** | 5 índices en migración v5 (idempotentes) | `database_helper.dart` | ~15 |
| 8 | **Transacciones SQLite** | `onUpgrade` envuelto en `db.transaction()` | `database_helper.dart` | ~5 |
| 9 | **ORDER BY explícito** | `getPendingNotes()` con `updated_at ASC` | `database_helper.dart` | 1 |
| 10 | **Protección user==null** | `_getUserNotesQuery()` retorna null, no lanza excepción | `firestore_service.dart` | ~10 |
| 11 | **Merge fortalecido** | Detección de duplicados por contentHash, contadores, logging | `storage_service.dart` | ~30 |
| 12 | **Optimización merge** | Reduce consultas repetidas, separa offline/cloud notes | `storage_service.dart` | ~10 |

---

## 📊 MÉTRICAS DE RENDIMIENTO ESPERADAS

| Operación | Sin índices | Con índices v5 | Mejora |
|---|---|---|---|
| `getNotesByUser()` (1000 notas, 1 usuario) | Full scan | Index seek | ~10x-100x |
| `getPendingNotes()` (50 pendientes) | Full scan | Index seek | ~5x-10x |
| `getPinnedNotes()` | Full scan | Index seek | ~10x-100x |
| `findNoteByContentHash()` | Full scan | Index seek | ~100x |
| `deleteNote()` con userId | Full scan | Index seek | ~10x |
| `onUpgrade` migración v4→v5 | — | ~5ms (solo CREATE INDEX) | ✅ |

---

## 🧪 VERIFICACIÓN DE CONSISTENCIA

Antes de considerar cualquier modificación como completa, verificar:

### Lista de verificación

- [ ] **SQLite escribe primero** — ¿La operación escribe en SQLite antes que en Firestore?
- [ ] **Firebase no bloquea** — ¿La operación de Firestore se ejecuta sin `await` en el flujo principal?
- [ ] **Sin pérdida de datos offline** — ¿Las notas con `firestoreId == null` se preservan?
- [ ] **Merge preserva isPinned** — ¿`syncFromCloud()` preserva el estado local de `isPinned`?
- [ ] **Idempotencia** — ¿Ejecutar la operación dos veces produce el mismo resultado?
- [ ] **Sin regresiones de orden** — ¿El orden de las notas sigue siendo `created_at DESC`?
- [ ] **SyncStatus gestionado** — ¿Se marca como `pending` hasta confirmación de Firebase?
- [ ] **Manejo de errores** — ¿Los errores se capturan con `try/catch` y se registran?
- [ ] **Campos completos en Firestore** — ¿`updateNote()` incluye `title`, `content`, `updatedAt`, `userId`, `isPinned`, `contentHash`?
- [ ] **`dart analyze`** — ¿No hay nuevos errores ni warnings?
- [ ] **Reentrancia** — ¿`syncFromCloud()` evita ejecuciones paralelas?
- [ ] **`deleteNote()` seguro** — ¿Filtra por `userId`?
- [ ] **Migraciones atómicas** — ¿`onUpgrade` usa `db.transaction()`?
- [ ] **Índices idempotentes** — ¿Usan `IF NOT EXISTS`?
- [ ] **Timer no bloqueante** — ¿El timer periódico no interfiere con la UI?

---

## 🔧 MANTENIMIENTO

### Para agregar un nuevo campo a Note

1. Agregar al constructor y a `copyWith()` en `note.dart`
2. Agregar a `toMap()`, `toUpdateMap()` y `fromMap()` (SQLite)
3. Agregar a `toFirestoreMap()` y `fromFirestoreMap()` (Firestore)
4. Agregar a `FirestoreService.updateNote()` si debe sincronizarse en updates
5. Crear migración SQLite en `DatabaseHelper._initDB()` (`onUpgrade`) — dentro de transacción
6. Verificar que `syncFromCloud()` no destruya el nuevo campo durante el merge

### Para agregar una nueva colección Firestore

1. Crear el modelo Dart en `models/`
2. Agregar métodos CRUD en `FirestoreService`
3. Agregar métodos CRUD en `DatabaseHelper`
4. Agregar reglas en `firestore.rules`
5. Agregar índice compuesto en `firestore.indexes.json` si aplica
6. Desplegar rules e indexes con `firebase deploy --only firestore`

---

## 📜 HISTORIAL DE CAMBIOS

| Fecha | Versión | Cambio | Autor |
|---|---|---|---|
| 2026-07-17 | 1.0 | Documento inicial. Reglas post auditoría forense. | Buffy |
| 2026-07-17 | 2.0 | **Sync Engine 2.0**: deleteNote seguro, toUpdateMap, reentrancia, contentHash, timer periódico, SyncLogger, índices SQLite v5, transacciones onUpgrade, ORDER BY explícito, merge fortalecido. Todas las 6 incidencias resueltas y desplegadas. | Buffy |

---

*Este documento debe revisarse cada vez que se modifique el sistema de sincronización.*

---

## ✅ ESTADO ACTUAL — ERRORES CONOCIDOS RESUELTOS

| ID (anterior) | Severidad | Descripción | Estado |
|---|---|---|---|
| C1 | CRÍTICO | `deleteNote()` sin filtro de userId | ✅ RESUELTO |
| I1 | CRÍTICO | `toMap()` incluía `id` en UPDATE SQLite | ✅ RESUELTO (toUpdateMap) |
| C3 | ALTO | `syncFromCloud()` sin protección de reentrada | ✅ RESUELTO (flag _syncInProgress) |
| I2 | ALTO | `contentHash` no se enviaba en updateNote | ✅ RESUELTO |
| A1 | ALTO | Sin transacciones en migraciones SQLite | ✅ RESUELTO |
| S1 | ALTO | Sin índices SQLite | ✅ RESUELTO (v5) |
| D1 | ALTO | Migraciones sin transacciones | ✅ RESUELTO |
| E1 | ALTO | Excepción en _getUserNotesQuery si user null | ✅ RESUELTO |
| R1 | MEDIO | Errores silenciosos (solo debugPrint) | ✅ RESUELTO (SyncLogger) |
| R2 | MEDIO | Sin timer de reintentos | ✅ RESUELTO (Timer 60s) |
| Q1 | MEDIO | getPendingNotes sin ORDER BY | ✅ RESUELTO |
| P1 | MEDIO | Firestore sin paginación | ⚠️ PENDIENTE (bajo volumen actual) |
| M1 | ALTO | Conflictos multi-dispositivo sin notificación | ⚠️ PENDIENTE (mejora futura v2.1) |
