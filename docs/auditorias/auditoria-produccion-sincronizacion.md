# 🔬 AUDITORÍA DE INGENIERÍA — SISTEMA DE SINCRONIZACIÓN SQLite ↔ Firestore

> **Fecha:** 17 de julio de 2026
> **App:** Mis Apuntes
> **Nivel:** Producción
> **Alcance:** Concurrencia, integridad de datos, conflictos multi-dispositivo, atomicidad, recuperación ante fallos, rendimiento, índices, consumo de lecturas/escrituras, migraciones, consistencia de IDs, colas de sincronización, reintentos, manejo de errores y seguridad.

---

## 📋 RESUMEN DE SEVERIDAD

| Severidad | Cantidad | Descripción |
|---|---|---|
| 🔴 **CRÍTICO** | 2 | Pérdida de datos o violación de seguridad |
| 🟠 **ALTO** | 5 | Inconsistencia de datos o bloqueo de UI |
| 🟡 **MEDIO** | 6 | Degradación de rendimiento o UX |
| ⚪ **BAJO** | 4 | Mejora preventiva o documentación |

---

## 1. CONCURRENCIA

### 🔴 CRÍTICO — #C1: Eliminación durante sincronización en background

**Archivo:** `notas/lib/services/storage_service.dart`
**Función:** `deleteNote()` líneas 79-94
**Evidencia:**
```dart
static Future<int> deleteNote(int id) async {
    final notes = await _dbHelper.getNotes();  // ← Lee TODAS las notas (sin filtrar por user_id)
    final note = notes.firstWhere(
      (n) => n.id == id,
      orElse: () => Note(title: '', content: '', createdAt: ''),
    );
    final result = await _dbHelper.delete(id);  // ← Elimina de SQLite

    if (user != null && note.firestoreId != null) {
      FirestoreService.deleteNote(note.firestoreId!);  // ← Elimina de Firebase SIN await
    }
    return result;
}
```

**Problema:**
1. `getNotes()` sin filtro de `user_id` — busca en TODAS las notas, no solo las del usuario actual. Si otro usuario tiene una nota con el mismo ID local, podría eliminar la nota incorrecta.
2. La eliminación de Firebase es fire-and-forget. Si falla, la nota queda en Firebase pero no en SQLite → zombie.
3. No hay verificación de que la nota pertenezca al usuario actual antes de eliminar.

**Riesgo:** Eliminación de nota incorrecta, zombies en Firebase.

**Solución:** Filtrar por `userId`, hacer `await` en `FirestoreService.deleteNote`, verificar propiedad antes de eliminar.

---

### 🟠 ALTO — #C2: Background sync sin orden de operaciones

**Archivo:** `notas/lib/services/storage_service.dart`
**Funciones:** `_syncNoteToCloudBackground()`, `_updateNoteToCloudBackground()`, `_syncImportedNoteToCloudBackground()`
**Evidencia:** Todas son fire-and-forget:
```dart
if (user != null) {
    _syncNoteToCloudBackground(noteWithId);  // ← Sin await
}
```

**Problema:** Si el usuario crea una nota (background sync inicia) y luego la elimina antes de que el sync termine, el orden de las operaciones en Firestore podría ser:
1. DELETE de Firestore (llega primero porque es más rápido)
2. ADD a Firestore (llega después)

Resultado: la nota eliminada reaparece en Firestore.

**Riesgo:** Notas eliminadas reaparecen en Firestore.

**Solución:** Implementar cola de operaciones con orden FIFO, o usar operaciones batch de Firestore.

---

### 🟠 ALTO — #C3: Múltiples instancias de syncFromCloud simultáneas

**Archivo:** `notas/lib/services/storage_service.dart`
**Función:** `syncFromCloud()` (completa)
**Evidencia:** No hay bloqueo de reentrada. Si `_loadInitialData()` y `RefreshIndicator.onRefresh()` se ejecutan simultáneamente, ambas llaman a `syncFromCloud()` en paralelo.

**Riesgo:** Condición de carrera durante el merge: el mismo `firestoreId` procesado dos veces puede causar duplicados.

**Solución:** Agregar un mutex/semáforo simple con `bool _isSyncing`.

---

## 2. INTEGRIDAD DE DATOS

### 🔴 CRÍTICO — #I1: Note.toMap() incluye `id` en UPDATE de SQLite

**Archivo:** `notas/lib/models/note.dart`
**Función:** `toMap()` línea 32
**Evidencia:**
```dart
Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'title': title,
      'content': content,
      'created_at': createdAt,
    };
    if (id != null) map['id'] = id;  // ← Incluye id en el SET del UPDATE
```

**Archivo:** `notas/lib/database/database_helper.dart`
**Función:** `update()` línea 47
```dart
Future<int> update(Note note) async {
    final db = await database;
    return db.update('notes', note.toMap(), where: 'id=?', whereArgs: [note.id]);
}
```

**Problema:** `toMap()` incluye `id` en el mapa de valores, y `db.update()` envía ese mapa completo como SET. SQLite está actualizando la columna `id` al mismo valor que ya tiene. Aunque es inocuo (no causa error porque `id` es `PRIMARY KEY AUTOINCREMENT`), es redundante y podría ocultar bugs.

**Riesgo:** Bajo en producción actual, pero si se cambia el valor de `id` en el Note sin querer, SQLite lanzará `SQLITE_CONSTRAINT`.

**Solución:** No incluir `id` en `toMap()` cuando se usa para update. Crear un método `toUpdateMap()` que excluya `id`.

---

### 🟠 ALTO — #I2: contentHash no se sincroniza en updateNote()

**Archivo:** `notas/lib/services/firestore_service.dart`
**Función:** `updateNote()` líneas 82-92
**Evidencia:**
```dart
await docRef.update({
    'title': note.title,
    'content': note.content,
    'updatedAt': DateTime.now().toIso8601String(),
    'userId': user.uid,
    'isPinned': note.isPinned,
    // ⚠️ contentHash NO ESTÁ AQUÍ
});
```

**Problema:** `contentHash` se envía en `addNote()` (vía `toFirestoreMap()`) pero no en `updateNote()`. Después de `syncFromCloud()`, cualquier nota que se haya actualizado pierde su `contentHash` en la nube. Si otro dispositivo escanea el QR de esa nota actualizada, no podrá detectar duplicados por hash.

**Riesgo:** Duplicados por QR en notas que fueron editadas.

**Solución:** Agregar `'contentHash': note.contentHash` al update.

---

### 🟡 MEDIO — #I3: Serialización inconsistente createdAt ↔ created_at

**Archivo:** `notas/lib/models/note.dart`
**Evidencia:**
```dart
// toMap() usa: 'created_at': createdAt
// fromMap() usa: createdAt: map['created_at']
// toFirestoreMap() usa: 'createdAt': createdAt
// fromFirestoreMap() usa: createdAt: map['createdAt']
```

**Problema:** Los nombres de campo son distintos entre SQLite (`created_at`) y Firestore (`createdAt`). Esto es intencional pero requiere mapeo explícito en cada dirección. Si se agrega un nuevo campo, hay que recordar mapearlo en 4 lugares distintos.

**Riesgo:** Bajo — funciona correctamente pero es frágil ante cambios futuros.

---

## 3. CONFLICTOS MULTI-DISPOSITIVO

### 🟠 ALTO — #M1: Estrategia Last-Write-Wins sin reloj vectorial

**Archivo:** `notas/lib/services/storage_service.dart`
**Función:** `syncFromCloud()` — merge por `updatedAt`
**Evidencia:**
```dart
if (cloudUpdated != null &&
    (localUpdated == null || cloudUpdated.isAfter(localUpdated))) {
    // Cloud gana
}
```

**Problema:** La comparación por timestamp no resuelve conflictos reales. Si dos dispositivos editan la misma nota al mismo tiempo, el que tenga el reloj ligeramente más adelantado gana, y los cambios del otro se pierden **sin advertencia al usuario**.

**Escenario de pérdida de datos:**
1. Dispositivo A descarga nota en T=10:00:00.000
2. Dispositivo B descarga nota en T=10:00:00.100
3. Usuario edita en A, guarda en T=10:00:01.000 → Firestore updatedAt = T1
4. Usuario edita en B, guarda en T=10:00:01.050 → Firestore updatedAt = T2
5. `syncFromCloud()` en A: T2 > T1 → cloud gana → cambios de A perdidos

**Riesgo:** Pérdida silenciosa de cambios del usuario.

**Solución:** Implementar merge a nivel de campo (title, content se fusionan) o detección de conflictos con notificación al usuario. Alternativa: usar `updatedBy` (userId de la última modificación) para al menos informar quién sobrescribió.

---

### 🟡 MEDIO — #M2: Nota offline creada en dos dispositivos

**Evidencia:** Cuando dos dispositivos crean una nota offline sin conexión, ambas reciben `firestoreId = null` y `syncStatus = 'pending'`. Al sincronizar:
1. Dispositivo A sube su nota → Firestore le asigna `firestoreId_A`
2. Dispositivo B sube su nota → Firestore le asigna `firestoreId_B`
3. `syncFromCloud()` en A: nota de B no existe en local → se inserta
4. `syncFromCloud()` en B: nota de A no existe en local → se inserta

**Resultado:** Aparecen dos notas duplicadas (una de cada dispositivo). Es comportamiento esperado pero el usuario no entiende por qué hay "notas fantasma".

**Riesgo:** Confusión del usuario.

**Solución:** Usar `contentHash` como identificador débil de duplicados, o generar `firestoreId` localmente (UUID v4) en lugar de esperar a que Firestore lo asigne.

---

## 4. ATOMICIDAD

### 🟠 ALTO — #A1: Operaciones no atómicas entre SQLite y Firestore

**Archivo:** `notas/lib/services/storage_service.dart`
**Función:** `addNote()` líneas 18-36
**Evidencia:**
```dart
final localId = await _dbHelper.insert(noteWithUser);  // SQLite ✅
_syncNoteToCloudBackground(noteWithId);  // Firestore 🌀 (sin await, fire-and-forget)
return finalNote;
```

**Problema:** No hay transacción entre SQLite y Firestore. Si SQLite inserta correctamente pero Firestore falla (timeout, red caída, regla de seguridad violada), la nota existe en SQLite pero no en Firestore. El mecanismo de reintento (`syncPendingNotes()`) lo recupera, pero hay una ventana de inconsistencia.

**Riesgo:** Inconsistencia temporal entre SQLite y Firestore.

**Solución:** El patrón actual es correcto para offline-first: SQLite siempre gana, Firestore es secundario. Pero se debe mejorar el monitoreo de errores.

---

### 🟡 MEDIO — #A2: deleteNote() elimina SQLite incluso si Firebase falla

**Archivo:** `notas/lib/services/storage_service.dart`
**Función:** `deleteNote()` líneas 79-94
**Evidencia:**
```dart
final result = await _dbHelper.delete(id);  // ✅ SQLite eliminado
// Si Firebase.deleteNote falla, ya es demasiado tarde
if (user != null && note.firestoreId != null) {
    FirestoreService.deleteNote(note.firestoreId!);  // Sin await
}
```

**Problema:** Si `_dbHelper.delete()` funciona y `FirestoreService.deleteNote()` falla, la nota queda como zombie en Firebase. Aparecerá de nuevo al hacer `syncFromCloud()`.

**Riesgo:** Notas eliminadas reaparecen.

**Solución:** Registrar el `firestoreId` para eliminación pendiente y reintentar. O mejor: marcar la nota como `syncStatus: 'deleted'` y eliminarla de Firebase primero, luego de SQLite.

---

## 5. RECUPERACIÓN ANTE FALLOS

### 🟡 MEDIO — #R1: Errores silenciosos en background sync

**Archivo:** `notas/lib/services/storage_service.dart`
**Evidencia en todas las funciones background:**
```dart
catch (e) {
    debugPrint('⚠️ _syncNoteToCloudBackground error: $e');  // ← Solo debugPrint
}
```

**Problema:** Todos los errores de sincronización en background se tragan con `debugPrint`. El usuario nunca sabe si una nota no se subió. En producción (release build), `debugPrint` no produce salida visible, por lo que los errores son completamente invisibles.

**Riesgo:** El usuario cree que sus notas están sincronizadas cuando no lo están.

**Solución:** Agregar notificación al usuario (SnackBar o indicador de estado de sincronización) y logging a un archivo o servicio de monitoreo.

---

### 🟡 MEDIO — #R2: Sin límite de reintentos en sync

**Archivo:** `notas/lib/services/storage_service.dart`
**Función:** `syncPendingNotes()`
**Evidencia:**
```dart
static Future<void> syncPendingNotes() async {
  // ...
  final pendingNotes = await _dbHelper.getPendingNotes();
  for (final note in pendingNotes) {
    await _syncNoteToCloud(note);  // ← Reintenta exactamente una vez
  }
}
```

**Problema:** `syncPendingNotes()` es el ÚNICO mecanismo de reintento y solo se ejecuta:
1. Al abrir la app (`_loadInitialData()`)
2. Manualmente vía `forceFullSync()`

Si Firebase está caído por 30 minutos, las notas pendientes no se reintentan hasta que el usuario reabra la app. No hay reintento periódico ni backoff exponencial.

**Riesgo:** Notas sin sincronizar durante horas.

**Solución:** Agregar un timer periódico (ej. cada 5 minutos) que ejecute `syncPendingNotes()` mientras la app esté en primer plano, con backoff exponencial.

---

## 6. RENDIMIENTO CON MILES DE NOTAS

### 🟡 MEDIO — #P1: Firestore descarga TODAS las notas para ordenar

**Archivo:** `notas/lib/services/firestore_service.dart`
**Función:** `getNotes()` líneas 30-49
**Evidencia:**
```dart
final snapshot = await query.get();  // ← Sin orderBy ni límite
// Ordenar por createdAt descendente en el cliente
notes.sort(...)  // ← Ordena en el cliente después de descargar TODO
```

**Problema:** Con 10,000 notas, esta función descarga los 10,000 documentos completos a través de la red para ordenarlos localmente. Costo: 10,000 lecturas de Firestore. Con `orderBy` server-side, Firestore podría devolver solo las primeras N usando `limit()`.

**Riesgo:** Alto costo en lecturas de Firestore (cada lectura cuesta $0.06/100,000), alta latencia en dispositivos con datos móviles lentos.

**Solución:** Agregar `orderBy('createdAt', descending: true).limit(50)` + paginación con `startAfter()`, usando los índices compuestos ya desplegados en `firestore.indexes.json`.

---

### 🟡 MEDIO — #P2: Sin paginación en HomePage

**Archivo:** `notas/lib/screens/home_page.dart`
**Evidencia:** `ListView.builder` usa `_notes.length` como `itemCount`. `_notes` contiene TODAS las notas.

**Problema:** Con 10,000 notas, SQLite devuelve 10,000 registros, se almacenan todos en memoria en `_notes`, y `ListView.builder` crea 10,000 items virtuales. Aunque `ListView.builder` es virtual, la lista completa está en memoria de Dart.

**Riesgo:** Uso excesivo de memoria RAM en dispositivos de gama baja.

**Solución:** Implementar paginación en SQLite con `LIMIT 50 OFFSET ?` y carga bajo demanda al hacer scroll.

---

### ⚪ BAJO — #P3: Sin índices SQLite para búsqueda

**Archivo:** `notas/lib/database/database_helper.dart`
**Función:** `searchNotes()`
**Evidencia:**
```dart
where: 'title LIKE ? OR content LIKE ?',
```

**Problema:** `LIKE '%query%'` en SQLite no puede usar índices. Escanea toda la tabla secuencialmente. Con 10,000 notas, cada búsqueda escanea 10,000 filas.

**Riesgo:** Búsqueda lenta en dispositivos de gama baja con muchas notas.

**Solución:** Crear índice SQLite: `CREATE INDEX idx_notes_search ON notes(title, content)`. O usar FTS5 (Full-Text Search) para búsqueda eficiente.

---

## 7. ÍNDICES SQLITE

### 🟠 ALTO — #S1: Sin índices SQLite

**Archivo:** `notas/lib/database/database_helper.dart`
**Función:** `_initDB()` línea 31
**Evidencia:** El `CREATE TABLE notes(...)` no incluye ninguna cláusula para índices adicionales.

**Consultas que se benefician de índices:**
| Consulta | Índice necesario |
|---|---|
| `WHERE user_id = ? ORDER BY created_at DESC` | `CREATE INDEX idx_notes_user ON notes(user_id, created_at DESC)` |
| `WHERE sync_status = 'pending'` | `CREATE INDEX idx_notes_sync ON notes(sync_status)` |
| `WHERE is_pinned = 1` | `CREATE INDEX idx_notes_pinned ON notes(is_pinned)` |
| `WHERE content_hash = ?` | `CREATE INDEX idx_notes_hash ON notes(content_hash)` |
| `WHERE imported_by_user_id = ?` | `CREATE INDEX idx_imported_user ON imported_notes(imported_by_user_id)` |

**Riesgo:** Degradación de rendimiento O(n) en todas las consultas a medida que crecen los datos.

**Solución:** Agregar migración v5 que cree estos índices. Son backward-compatible.

---

## 8. CONSUMO DE LECTURAS/ESCRITURAS FIRESTORE

### 🟡 MEDIO — #F1: Cada getNotes() cuesta N lecturas

**Archivo:** `notas/lib/services/firestore_service.dart`
**Función:** `getNotes()`
**Evidencia:** `query.get()` sin límite.

**Problema:** Cada vez que se abre la app, `_loadInitialData()` llama a `syncFromCloud()` que ejecuta `FirestoreService.getNotes()`. Si el usuario tiene 500 notas, son 500 lecturas de Firestore. Cada apertura cuesta 500 lecturas.

**Costo estimado:** Si el usuario abre la app 10 veces al día: 5,000 lecturas/día = 150,000 lecturas/mes = ~$0.09/mes (gratuito hasta 50,000/día). Aceptable, pero crece con el número de usuarios.

**Riesgo:** Costos crecientes con el número de usuarios activos.

**Solución:** Cachear timestamp de último sync y solo descargar notas con `updatedAt > lastSyncTimestamp`. Esto requiere agregar `orderBy('updatedAt')` y el índice compuesto correspondiente.

---

### ⚪ BAJO — #F2: Eliminación individual vs batch

**Archivo:** `notas/lib/services/firestore_service.dart`
**Función:** `deleteNote()`
**Evidencia:** Elimina un documento a la vez.

**Riesgo:** Si el usuario elimina 20 notas en rápida sucesión, son 20 operaciones de eliminación individuales.

**Solución:** Usar `WriteBatch` de Firestore para agrupar eliminaciones cuando sea posible.

---

## 9. MIGRACIONES DE BASE DE DATOS

### 🟠 ALTO — #D1: onUpgrade no protegido contra fallos parciales

**Archivo:** `notas/lib/database/database_helper.dart`
**Función:** `_initDB()` — `onUpgrade`
**Evidencia:**
```dart
onUpgrade: (db, oldVersion, newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE notes ADD COLUMN user_id TEXT');
      await db.execute('ALTER TABLE notes ADD COLUMN firestore_id TEXT');
      await db.execute("ALTER TABLE notes ADD COLUMN sync_status TEXT DEFAULT 'pending'");
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE notes ADD COLUMN is_pinned INTEGER DEFAULT 0');
    }
    if (oldVersion < 4) {
      try {
        await db.execute('ALTER TABLE notes ADD COLUMN content_hash TEXT');
      } catch (e) {
        // Puede fallar si ya existe ← Manejo de error ok
      }
      await db.execute('''CREATE TABLE IF NOT EXISTS imported_notes(...)''');
    }
}
```

**Problema:** Si la migración de v3 a v4 falla a MEDIO camino (después de agregar `content_hash` pero antes de crear `imported_notes`), la base de datos queda en un estado inconsistente. sqflite no usa transacciones en `onUpgrade` a menos que se especifique explícitamente.

**Riesgo:** Corrupción de base de datos si una migración falla.

**Solución:** Encerrar cada bloque de migración en su propia transacción SQLite (`db.transaction()`).

---

### 🟡 MEDIO — #D2: Sin migración hacia atrás (downgrade)

**Evidencia:** No hay bloque `onDowngrade` definido.

**Riesgo:** Si se instala una versión anterior de la app sobre una base de datos más nueva, sqflite lanzará una excepción.

**Solución:** Agregar `onDowngrade: onDatabaseDowngradeDelete` para borrar y recrear, o mejor, manejar versiones hacia atrás.

---

## 10. CONSISTENCIA DE IDs

### 🟡 MEDIO — #ID1: IDs locales no son estables entre dispositivos

**Evidencia:** `id` es `INTEGER PRIMARY KEY AUTOINCREMENT` local a cada dispositivo. No hay correlación entre `id` en Dispositivo A y `id` en Dispositivo B.

**Problema:** El `createdNoteId` en `imported_notes` apunta al `id` local de la nota creada. Este ID no sirve en otro dispositivo ni persiste después de `syncFromCloud()` (que podría re-asignar IDs si hay merge).

**Riesgo:** El campo `createdNoteId` en imported_notes no es confiable como FK.

**Solución:** Usar `firestoreId` de la nota creada en lugar del `id` local para referencias cruzadas.

---

### ⚪ BAJO — #ID2: firestoreId se genera del lado del servidor

**Evidencia:** `FirestoreService.addNote()` usa `_notesCollection.add()` que genera el ID automáticamente.

**Problema:** La nota no tiene `firestoreId` hasta que el background sync termina. Durante ese tiempo, si la app se cierra, la nota existe en SQLite pero no tiene forma de vincularse con Firestore.

**Riesgo:** Bajo — `syncPendingNotes()` lo reintenta.

**Solución:** Generar `firestoreId` localmente con UUID v4 y usar `doc(uuid).set()` en lugar de `add()`.

---

## 11. COLAS DE SINCRONIZACIÓN

### 🟡 MEDIO — #Q1: Sin cola FIFO para operaciones offline

**Evidencia:** No hay estructura de cola. `getPendingNotes()` devuelve todas las notas con `syncStatus = 'pending'` sin orden específico.

**Problema:** Si el usuario crea 10 notas offline y luego recupera conexión, `syncPendingNotes()` las sube en orden arbitrario. No hay garantía de que se suban en el mismo orden en que fueron creadas.

**Riesgo:** Las notas creadas offline podrían aparecer en distinto orden en Firestore.

**Solución:** Agregar `ORDER BY id ASC` o `ORDER BY created_at ASC` en `getPendingNotes()`.

---

### ⚪ BAJO — #Q2: Sin límite de tamaño en cola

**Evidencia:** No hay límite de notas pendientes.

**Riesgo:** Si un usuario crea 1000 notas offline, todas se marcan como `pending`. Al recuperar conexión, `syncPendingNotes()` ejecuta 1000 operaciones HTTP en secuencia sin límite de concurrencia.

**Solución:** Agregar límite de concurrencia (ej. 5 notas en paralelo) y un límite máximo de pendientes (ej. 500).

---

## 12. MANEJO DE ERRORES

### 🟠 ALTO — #E1: FirestoreService lanza Exception que nadie captura

**Archivo:** `notas/lib/services/firestore_service.dart`
**Funciones:** `_getUserNotesQuery()` y `_getUserImportedQuery()`
**Evidencia:**
```dart
static Query _getUserNotesQuery() {
    final user = currentUser;
    if (user == null) {
      throw Exception('Usuario no autenticado');  // ← Puede lanzar al llamante
    }
    return _notesCollection.where('userId', isEqualTo: user.uid);
}
```

**Problema:** Si `currentUser` es null cuando se llama a `getNotes()`, lanza una excepción. Aunque `getNotes()` tiene try/catch, otras funciones que usan `_getUserNotesQuery()` directamente podrían no capturarlo.

**Riesgo:** Crash de la app si el usuario cierra sesión mientras se ejecuta una operación de Firestore.

**Solución:** Devolver `Query?` con null check en lugar de lanzar excepción.

---

### 🟡 MEDIO — #E2: SweetAlert.show() sin verificar mounted

**Evidencia:** Múltiples llamadas a `SweetAlert.show()` en `_togglePinNote()`, `_navigateToScanner()`, etc.

Aunque usan `if (mounted)` antes de la llamada, no todas las rutas de código lo verifican.

**Riesgo:** `setState()` después de dispose.

**Solución:** Consistencia en verificación de `mounted`.

---

## 13. SEGURIDAD

### ✅ #S1: Firestore Security Rules (RESUELTO en Incidencia #5)

Reglas desplegadas en Firebase. Protección por `userId` para `notes` y `imported_notes`. Inmutabilidad de imported_notes.

---

### ⚪ BAJO — #S2: Sin rate limiting en cliente

**Evidencia:** No hay limitación de velocidad en llamadas a Firestore.

**Riesgo:** Un loop accidental podría consumir el presupuesto de lecturas/escrituras de Firestore.

**Solución:** Agregar throttle/debounce en operaciones frecuentes (como actualización de pin).

---

## 📊 TABLA COMPLETA DE HALLAZGOS

| ID | Área | Severidad | Archivo | Descripción |
|---|---|---|---|---|
| C1 | Concurrencia | 🔴 **CRÍTICO** | `storage_service.dart` | `deleteNote()` no filtra por userId, Firebase sin await |
| I1 | Integridad | 🔴 **CRÍTICO** | `note.dart` / `database_helper.dart` | `toMap()` incluye `id` en UPDATE |
| C2 | Concurrencia | 🟠 ALTO | `storage_service.dart` | Background sync sin orden FIFO |
| C3 | Concurrencia | 🟠 ALTO | `storage_service.dart` | `syncFromCloud()` sin protección de reentrada |
| I2 | Integridad | 🟠 ALTO | `firestore_service.dart` | `contentHash` no se sincroniza en update |
| M1 | Conflictos | 🟠 ALTO | `storage_service.dart` | Last-Write-Wins sin notificación de conflicto |
| A1 | Atomicidad | 🟠 ALTO | `storage_service.dart` | Operaciones no atómicas SQLite ↔ Firestore |
| S1 | Índices | 🟠 ALTO | `database_helper.dart` | Sin índices SQLite en tablas |
| D1 | Migraciones | 🟠 ALTO | `database_helper.dart` | `onUpgrade` sin transacciones |
| E1 | Errores | 🟠 ALTO | `firestore_service.dart` | Excepción no capturada si user es null |
| I3 | Integridad | 🟡 MEDIO | `note.dart` | Serialización inconsistente SQLite/Firestore names |
| M2 | Conflictos | 🟡 MEDIO | `storage_service.dart` | Notas offline duplicadas en multi-dispositivo |
| A2 | Atomicidad | 🟡 MEDIO | `storage_service.dart` | Delete SQLite exitoso, Firebase falla |
| R1 | Recuperación | 🟡 MEDIO | `storage_service.dart` | Errores silenciosos en background sync |
| R2 | Recuperación | 🟡 MEDIO | `storage_service.dart` | Sin timer de reintentos periódicos |
| P1 | Rendimiento | 🟡 MEDIO | `firestore_service.dart` | Firestore descarga todo sin límite |
| P2 | Rendimiento | 🟡 MEDIO | `home_page.dart` | Sin paginación en UI |
| F1 | Firestore | 🟡 MEDIO | `firestore_service.dart` | Sin cache de timestamp de último sync |
| D2 | Migraciones | 🟡 MEDIO | `database_helper.dart` | Sin onDowngrade |
| ID1 | IDs | 🟡 MEDIO | `imported_note.dart` | `createdNoteId` usa id local, no firestoreId |
| Q1 | Colas | 🟡 MEDIO | `database_helper.dart` | `getPendingNotes()` sin ORDER BY |
| P3 | Rendimiento | ⚪ BAJO | `database_helper.dart` | `LIKE '%query%'` sin índice FTS |
| F2 | Firestore | ⚪ BAJO | `firestore_service.dart` | Sin batch en eliminaciones múltiples |
| ID2 | IDs | ⚪ BAJO | `firestore_service.dart` | `firestoreId` generado server-side |
| Q2 | Colas | ⚪ BAJO | `storage_service.dart` | Sin límite de concurrencia en sync |
| S2 | Seguridad | ⚪ BAJO | (cliente) | Sin rate limiting |

---

## ✅ ACCIONES RECOMENDADAS POR PRIORIDAD

### 🔴 PRÓXIMAS CORRECCIONES (Crítico)

| ID | Acción | Archivo |
|---|---|---|
| C1 | Filtrar `deleteNote()` por `userId`, await en Firebase delete | `storage_service.dart` |
| I1 | Crear `toUpdateMap()` sin `id` | `note.dart` |

### 🟠 SIGUIENTES (Alto)

| ID | Acción | Archivo |
|---|---|---|
| C2 | Cola FIFO de operaciones con orden garantizado | `storage_service.dart` |
| C3 | Mutex en `syncFromCloud()` | `storage_service.dart` |
| I2 | Agregar `contentHash` a `FirestoreService.updateNote()` | `firestore_service.dart` |
| M1 | Notificar al usuario en conflictos de merge | `storage_service.dart` |
| S1 | Migración v5: crear índices SQLite | `database_helper.dart` |
| D1 | Encerrar migraciones en `db.transaction()` | `database_helper.dart` |
| E1 | Devolver `Query?` en lugar de lanzar Exception | `firestore_service.dart` |

### 🟡 FUTURAS (Medio)

| ID | Acción |
|---|---|
| R1 | Indicador visual de estado de sincronización |
| R2 | Timer periódico con backoff exponencial |
| P1 | `orderBy('createdAt').limit(50)` + índices compuestos |
| P2 | Paginación en ListView con limit/offset |
| F1 | Cache de timestamp de último sync |
| D2 | Manejar `onDowngrade` |
| Q1 | `ORDER BY id ASC` en `getPendingNotes()` |

---

*Fin del informe de auditoría de ingeniería de producción.*
