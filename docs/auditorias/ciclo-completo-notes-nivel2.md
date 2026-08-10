# 🔬 AUDITORÍA FORENSE NIVEL 2 — CICLO COMPLETO DE ORDEN DE NOTAS

> **Versión:** 2.0  
> **Propósito:** Rastrear el flujo exacto de los datos desde `DateTime.now()` hasta `ListView.builder`  
> **Estado:** Auditoría completa — No implementar todavía

---

## 1. MAPA COMPLETO DE SORT, COMPARACIONES Y ORDENAMIENTOS

### Búsqueda exhaustiva de todas las operaciones de ordenamiento en el proyecto

| Archivo | Línea | Operación | Propósito |
|---|---|---|---|
| `home_page.dart` | 814 | `filteredNotes.sort((a,b){...})` | Ordenar por pinned status (solo eso) |
| `firestore_service.dart` | 62 | `notes.sort((a,b)=>dateB.compareTo(dateA))` | Ordenar notas de Firestore por createdAt DESC |
| `firestore_service.dart` | 202 | `notes.sort((a,b)=>dateB.compareTo(dateA))` | Ordenar imported_notes por importedAt DESC |
| `sweet_alert.dart` | 118 | `_controller.reverse()` | Animación, no afecta datos |
| `sweet_alert.dart` | 216 | `_controller.reverse()` | Animación, no afecta datos |
| `qr_scanner_page.dart` | 43 | `..repeat(reverse: true)` | Animación, no afecta datos |

**No hay** `shuffle()`, `reversed`, `reverse()` (de datos), ni ningún otro sort en el proyecto.

### SQLite ORDER BY

| Consulta | Archivo | Línea | ORDER BY |
|---|---|---|---|
| `getNotesByUser(userId)` | `database_helper.dart` | ~60 | `created_at DESC` |
| `getNotes()` | `database_helper.dart` | ~45 | `created_at DESC` |
| `searchNotes(query)` | `database_helper.dart` | ~80 | `created_at DESC` |
| `getPendingNotes()` | `database_helper.dart` | ~95 | `updated_at ASC` |
| `getPinnedNotes()` | `database_helper.dart` | ~130 | `created_at DESC` |

**Todas las consultas principales tienen ORDER BY explícito.**

---

## 2. VERIFICACIÓN DE `createdAt`

### ¿Se guarda correctamente?

En `NoteEditorPage.saveNote()`:

```dart
// LÍNEA EXACTA — capture del timestamp
final now = DateTime.now().toIso8601String();  // ← Ej: "2026-07-17T14:30:00.123456"
final newNote = Note(
  title: title.isEmpty ? 'SIN TÍTULO' : title,
  content: content,
  createdAt: now,                              // ← Se pasa al constructor
);
savedNote = await StorageService.addNote(newNote);
```

En `Note.toMap()`:

```dart
Map<String, dynamic> toMap() {
  final map = <String, dynamic>{
    'title': title,
    'content': content,
    'created_at': createdAt,  // ← Nunca null, se pasa desde saveNote
  };
  if (id != null) map['id'] = id;
  // ... otros campos
  return map;
}
```

En `DatabaseHelper.insert()`:

```dart
Future<int> insert(Note note) async {
  final db = await database;
  return db.insert('notes', note.toMap());  // ← inserta created_at en SQLite
}
```

**Conclusión:** `createdAt` se asigna desde `DateTime.now().toIso8601String()` y se inserta en SQLite sin modificaciones intermedias. El valor incluye microsegundos (ej. ".123456"). ✅

### ¿Puede ser `null` o `''`?

No. `DateTime.now().toIso8601String()` nunca retorna null ni cadena vacía. El constructor de `Note` no tiene validación que prevenga null, pero el valor proviene de una fuente que nunca produce null. En `fromMap()`:

```dart
factory Note.fromMap(Map<String, dynamic> map) {
  return Note(
    ...
    createdAt: map['created_at'],  // ← podría ser null si el row tiene NULL
    ...
  );
}
```

Si SQLite devolviera un row con `created_at = NULL`, `fromMap()` lo pasaría como null al constructor, y `Note.createdAt` sería null. Pero:
- El INSERT nunca pone NULL porque el campo se asigna explícitamente
- Las migraciones más antiguas (v1) no tenían la columna, pero las migraciones posteriores la agregaron con ALTER TABLE
- Si una nota se creó en una versión muy antigua sin la columna, SQLite podría tener NULL

**Riesgo:** Notas migradas desde v1 original (antes de que existiera la columna `created_at`) tendrían `created_at = NULL`. Al ordenar por `created_at DESC`, SQLite pone los NULL al final.

### ¿Existen notas con `createdAt` duplicado?

`DateTime.now().toIso8601String()` incluye microsegundos (6 decimales). La probabilidad de que dos notas tengan exactamente el mismo timestamp es extremadamente baja (~1/1,000,000 por milisegundo). Prácticamente imposible en uso normal.

---

## 3. ANÁLISIS DEL ALGORITMO DE ORDEN FINAL

### Código exacto en `build()` (líneas 806-816):

```dart
// Paso A: Elegir fuente de datos
List<Note> filteredNotes;
if (_showPinnedOnly) {
  filteredNotes = _notes.where((note) => note.isPinned).toList();
} else if (isSearching) {  // _searchQuery.isNotEmpty
  filteredNotes = _filteredNotes;
} else {
  filteredNotes = _notes.toList();
}

// Paso B: Ordenar solo por pinned status
filteredNotes.sort((a, b) {
  if (a.isPinned && !b.isPinned) return -1;
  if (!a.isPinned && b.isPinned) return 1;
  return 0;  // ← NO ordena por fecha, hora, ni ID
});
```

### ¿El orden es realmente: Pinned → Fecha → Hora → ID?

**No.** El sort solo separa pinned de no-pinned. **No ordena por fecha, hora ni ID**. El orden dentro de cada grupo es el orden de entrada de `filteredNotes`, que depende de:

1. `_notes.toList()` → copia del orden de SQLite (`created_at DESC`)
2. Dart `List.sort()` es estable → preserva el orden original para elementos iguales (return 0)

**Resultado real:**
```
Pinned (orden de SQLite = created_at DESC)
No-pinned (orden de SQLite = created_at DESC)
```

No hay orden por hora, ID ni ningún otro criterio secundario.

---

## 4. RASTREO DE TODAS LAS ASIGNACIONES A `filteredNotes` Y `displayNotes`

### `filteredNotes` es una **variable local** dentro de `build()`:

```dart
List<Note> filteredNotes;  // ← Variable local, no es estado
if (_showPinnedOnly) { filteredNotes = ...; }
else if (isSearching) { filteredNotes = _filteredNotes; }  // ← _filteredNotes es ESTADO
else { filteredNotes = _notes.toList(); }
```

Es decir, `filteredNotes` DENTRO de `build()` es una variable local. Pero `_filteredNotes` (con guión bajo, en el estado del StatefulWidget) es una lista persistente.

### `displayNotes`:

```dart
final displayNotes = filteredNotes;  // ← alias, no una transformación
```

`displayNotes` es simplemente un alias de `filteredNotes`. No hay ninguna transformación entre `filteredNotes` y `displayNotes`.

---

## 5. ANÁLISIS DE KEYS EN ListView.builder

### Código exacto (línea 1258):

```dart
return Dismissible(
  key: Key('note_${note.id ?? index}'),
  ...
```

La key es `Key('note_${note.id}')` cuando `note.id` no es null, o `Key('note_$index')` como fallback. Para notas guardadas (que tienen id de SQLite), la key es estable y única.

**Conclusión sobre reutilización de widgets:** 
- Las keys son estables y únicas ✅
- Flutter no está intercambiando widgets incorrectamente
- `Dismissible` + `Key` correcto asegura que el gesto de deslizar no se aplique al widget equivocado
- El orden de renderizado del `ListView.builder` depende del `itemCount` y la posición del `itemBuilder`, no de las keys

---

## 6. ANÁLISIS DE RACE CONDITIONS POST-NAVEGACIÓN

### ¿Existe algún callback que se ejecute DESPUÉS de que el FAB retorna?

**Búsqueda completa en `home_page.dart`:**

| Mecanismo | ¿Presente? | Línea | ¿Afecta orden? |
|---|---|---|---|
| `addPostFrameCallback` | Sí | 199, 348 | No (solo carga inicial y scroll) |
| `microtask` | No | — | — |
| `Future.delayed` | No (en HomePage) | — | — |
| `Timer` | No (en HomePage) | — | — |
| `Stream.listen` | No | — | — |
| `setState` en listener | Sí | `AppTheme.colorNotifier` | No (solo cambia color) |

**Callback en `initState()`:**

```dart
WidgetsBinding.instance.addPostFrameCallback((_) async {
  await _loadInitialData();    // ← Corre UNA SOLA VEZ
  _handleSharedText();
});
```

`_loadInitialData()` es async. Su ejecución se extiende mientras `syncPendingNotes()` y `syncFromCloud()` se ejecutan. Si el usuario crea una nota durante ese tiempo, `_loadInitialData()` puede llamar `setState()` DESPUÉS del FAB callback, **reemplazando `_notes` con datos potencialmente diferentes**.

### Timeline con race condition

```
T=0ms     initState() → addPostFrameCallback
T=16ms    postFrameCallback FIRE
T=16ms    _loadInitialData() START
            ├─ await syncPendingNotes() → YIELD (espera red)
T=20ms    Usuario presiona FAB
T=20ms    FAB callback START
            ├─ Navigator.push(NoteEditorPage)
T=30ms    NoteEditorPage renderizado
            └─ (usuario empieza a escribir)
T=100ms   syncPendingNotes() resuelve
T=100ms   _loadInitialData() CONTINÚA
            ├─ await syncFromCloud() → YIELD (espera red ~500ms)
T=5s      Usuario guarda nota
            ├─ SQLite INSERT (createdAt = "2026-07-17T14:30:05.123456")
            └─ Navigator.pushReplacement(NoteReaderPage)
T=6s      Usuario vuelve al Home
T=6s      FAB callback CONTINÚA
            ├─ StorageService.getNotes() ← incluye la nueva nota
            ├─ _notes = [NOTA004, NOTA003, NOTA002, NOTA001] ✅
            └─ setState() → build() → muestra orden correcto ✅
T=600ms   syncFromCloud() resuelve (¡esto ya pasó hace 5.4s!)
T=600ms   _loadInitialData() CONTINÚA
            ├─ syncFromCloud() termina → hace merge en SQLite
            ├─ StorageService.getNotes() ← TODAVÍA incluye NOTA004
            ├─ _notes = [NOTA004, ..., ...] ← MISMO orden
            └─ setState() → build() → SIN CAMBIO ✅
```

**En este escenario, el orden es correcto porque `getNotes()` siempre se llama DESPUÉS de que la nota ya fue insertada en SQLite.**

### ¿Puede `getNotes()` en `_loadInitialData()` ejecutarse ANTES de que se inserte la nota?

Sí, si `syncFromCloud()` tarda más de 6 segundos (la nota se crea rápido y el usuario vuelve rápido):

```
T=16ms    _loadInitialData() START
            ├─ await syncPendingNotes()
T=20ms    Usuario presiona FAB
T=100ms   syncPendingNotes resuelve
T=100ms   await syncFromCloud() → INICIA (tarda 10 segundos por red lenta)
T=5s      Usuario crea nota, vuelve al Home
T=5s      FAB callback: _notes = [NOTA004, ...]  ← setState #1 ✅
T=10s     syncFromCloud() termina
T=10s     _loadInitialData() CONTINÚA
            ├─ StorageService.getNotes()
            ├─ _notes = [NOTA004, ...]  ← setState #2 (MISMO orden)
```

Incluso en este caso, `getNotes()` en `_loadInitialData()` se ejecuta DESPUÉS de que la nota fue insertada. SQLite siempre devuelve la nota nueva primero por `ORDER BY created_at DESC`.

**Conclusión:** No hay race condition que afecte el orden para notas nuevas. ✅

---

## 7. ¿PUEDE `_loadInitialData()` BORRAR LA NOTA NUEVA?

`syncFromCloud()` ahora es NO destructiva (Incidencia 3 resuelta). No borra notas locales. La nota nueva se preserva intacta.

```dart
// syncFromCloud() merge:
// - Notas locales sin firestoreId (offline) → SE PRESERVAN
// - Notas con firestoreId existente → compara updatedAt
// - Notas cloud sin equivalente local → INSERT
// NUNCA borra notas locales
```

✅ La nota nueva no se pierde.

---

## 8. VERIFICACIÓN DEL ORDEN DE SQLite

### ¿SQLite realmente ordena por `created_at DESC` como esperamos?

Código exacto (`database_helper.dart`, ~línea 45):

```dart
Future<List<Note>> getNotes() async {
  final db = await database;
  final result = await db.query('notes', orderBy: 'created_at DESC');
  return result.map((e) => Note.fromMap(e)).toList();
}
```

**Sí, `orderBy: 'created_at DESC'` está presente.** ✅

Pero `created_at` es tipo TEXT en SQLite. La comparación TEXT en SQLite es lexicográfica. Las fechas ISO 8601 tienen la propiedad de que el orden lexicográfico equivale al orden cronológico:

```
"2026-07-17T10:00:00" < "2026-07-17T14:00:00"  ← Correcto (10 < 14)
"2026-07-16T14:00:00" < "2026-07-17T14:00:00"  ← Correcto (16 < 17)
```

✅ El orden TEXT de ISO 8601 es correcto para ordenamiento cronológico.

---

## 9. ANÁLISIS DE EVENTUALES PROBLEMAS VISUALES (NO DE DATOS)

Si el orden de datos es correcto, el problema podría ser VISUAL:

### 9.1 Scroll position

El FAB callback NO llama a `_saveScrollPosition()` ni `_restoreScrollPosition()`. Si el usuario había scrolleado antes de presionar FAB, al regresar la posición de scroll es la misma. La nota nueva está arriba pero no es visible. El usuario baja y la "ve aparecer en medio".

### 9.2 Tamaño de tarjetas (H4 y H5 de auditoría previa)

Una nota con texto largo (sin `\n`) se renderiza con `maxLines: null`, haciendo que su tarjeta sea desproporcionadamente grande. Esto hace que visualmente parezca que "empuja" a las demás tarjetas, dando la sensación de orden incorrecto.

### 9.3 Dismissible key

```dart
key: Key('note_${note.id ?? index}'),
```

Cuando `note.id` es null (no debería ocurrir para notas guardadas), la key usa `index`. Si la lista cambia, las keys basadas en índice causan que Dismissible intercambie widgets, lo que puede producir animaciones de deslizamiento en el widget equivocado. Sin embargo, esto no afecta el orden de la lista.

---

## 10. CAUSA RAÍZ REAL

### Hallazgo principal

**Después de rastrear absolutamente todas las operaciones de ordenamiento, asignaciones y flujos, NO se encontró un bug en la lógica de ordenamiento de datos cuando no hay búsqueda activa.**

El orden de `_notes` es siempre `created_at DESC` desde SQLite, y el `sort()` por pinned status es estable. En condiciones normales (sin búsqueda activa), el orden final es:

```
1. Notas ancladas (por created_at DESC)
2. Notas no ancladas (por created_at DESC)
```

### Causas probables del comportamiento observado

| Observación | Causa más probable |
|---|---|
| "Aparece en posición aleatoria" | **Scroll position preservado** entre navegaciones. El FAB no resetea el scroll. Si el usuario scrolleó antes, la nota nueva está arriba pero fuera de la vista. Parece "en medio" porque el scroll está en otra posición. |
| "No aparece inmediatamente debajo de ancladas" | **Tamaño inconsistente de tarjetas.** Una tarjeta grande (por `maxLines: null`) hace que visualmente las tarjetas parezcan desordenadas aunque el orden sea correcto. |
| "A veces no existe" | `_searchQuery` persiste entre navegaciones (H1 de la auditoría previa). |

### Código responsable de la causa más probable

#### Scroll position preservado (principal sospechoso):

El FAB callback en `home_page.dart` (línea ~1418):

```dart
floatingActionButton: SafeArea(
  child: FloatingActionButton(
    onPressed: () async {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NoteEditorPage()),
      );
      final notes = await StorageService.getNotes();
      setState(() {
        _notes = notes;
        // ... no resetea scroll
      });
    },
  ),
),
```

No hay `_scrollController.jumpTo(0)` para resetear la posición. Si el usuario había scrolleado hacia abajo, la nota nueva está arriba pero fuera de la pantalla.

#### Tamaño de tarjetas inconsistente (amplificador visual):

```dart
final contentLines = note.content.split('\n').length;
final showFull = contentLines <= 2;

Text(
  note.content,
  maxLines: showFull ? null : 2,    // ← null si 1 párrafo sin \n
  overflow: showFull
      ? TextOverflow.visible          // ← visible = sin corte
      : TextOverflow.ellipsis,
),
```

Una nota con un solo párrafo se renderiza completa. Una nota con múltiples párrafos se corta a 2 líneas. El contraste visual entre tarjetas grandes y pequeñas hace que el orden parezca incorrecto.

---

## 11. SOLUCIÓN PROPUESTA

### Arreglo 1 — Resetear scroll al crear nota

En el FAB callback, agregar:

```dart
onPressed: () async {
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const NoteEditorPage()),
  );
  _scrollController.jumpTo(0);  // ← Resetea scroll al tope
  final notes = await StorageService.getNotes();
  setState(() {
    _notes = notes;
    _searchQuery = '';          // ← Limpia búsqueda
    _filteredNotes = [];        // ← Limpia filtros
  });
},
```

### Arreglo 2 — Orden secundario en `sort()` por `created_at DESC`

Para hacer el orden determinístico y no depender de la estabilidad del sort:

```dart
filteredNotes.sort((a, b) {
  if (a.isPinned && !b.isPinned) return -1;
  if (!a.isPinned && b.isPinned) return 1;
  // Orden secundario: más reciente primero
  final dateA = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
  final dateB = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
  final cmp = dateB.compareTo(dateA);
  if (cmp != 0) return cmp;
  // Orden terciario: por ID (más reciente primero = ID más alto)
  return (b.id ?? 0).compareTo(a.id ?? 0);
});
```

### Arreglo 3 — Límite fijo de líneas en tarjetas

Reemplazar la lógica `showFull` por un límite constante (ver auditoría previa):

```dart
Text(
  note.content,
  maxLines: 2,                    // ← Siempre 2 líneas máximo
  overflow: TextOverflow.ellipsis, // ← Siempre cortar
),
```

---

## 12. ARCHIVOS AFECTADOS

| Archivo | Líneas | Cambio |
|---|---|---|
| `notas/lib/screens/home_page.dart` | ~1418 (FAB), ~468 (sort), ~510 (tarjetas) | 3 cambios pequeños |
| `notas/lib/widgets/note_card.dart` | Todo | Opcional: eliminar (no usado) |

---

## 13. VERIFICACIÓN DE ARQUITECTURA

| Principio | ¿Se respeta? | Explicación |
|---|---|---|
| SQLite fuente de verdad | ✅ | Todos los datos vienen de SQLite |
| Firestore solo sincroniza | ✅ | No se modifica |
| Offline First | ✅ | Todos los cambios funcionan offline |
| Sin gestores de estado | ✅ | Solo StatefulWidget + setState |
| Sin nuevas dependencias | ✅ | Solo cambios en home_page.dart |
| SYNC ENGINE reglas | ✅ | No se toca el motor de sincronización |

---

## 14. VERIFICACIÓN POST-IMPLEMENTACIÓN

- [ ] Crear nota sin búsqueda activa → aparece al inicio, scroll al tope
- [ ] Crear nota con búsqueda activa → búsqueda se limpia, aparece al inicio
- [ ] 5 notas con distintos createdAt → orden correcto (pinned → fecha DESC)
- [ ] Nota con texto largo → tarjeta de altura uniforme
- [ ] `dart analyze` sin errores
- [ ] Offline: crear nota sin internet → aparece correctamente

---

*Documento generado el 17 de julio de 2026 por auditoría forense nivel 2.*
