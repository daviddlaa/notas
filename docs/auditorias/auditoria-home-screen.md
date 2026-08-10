# 🔍 AUDITORÍA FORENSE — HOME SCREEN

> **Versión:** 1.0  
> **Alcance:** Pantalla Home (`home_page.dart`), tarjetas (`note_card.dart`), editor (`note_editor_page.dart`)  
> **Propósito:** Identificar causa raíz de orden incorrecto de notas y tarjetas de tamaño inconsistente  
> **Estado:** Diagnóstico completo — pendiente de aprobación para implementar

---

## 📋 TABLA DE CONTENIDOS

- [Resumen ejecutivo](#resumen-ejecutivo)
- [PROBLEMA 1 — Orden incorrecto](#problema-1--orden-incorrecto-de-las-notas)
  - [Flujo completo de creación de nota](#flujo-completo-de-creación-de-nota)
  - [Hallazgos detallados](#hallazgos-detallados-problema-1)
  - [Causa raíz](#causa-raíz-problema-1)
  - [Archivos y líneas responsables](#archivos-y-líneas-responsables-problema-1)
- [PROBLEMA 2 — Tarjetas de tamaño inconsistente](#problema-2--tarjetas-de-tamaño-inconsistente)
  - [Anatomía de la tarjeta actual](#anatomía-de-la-tarjeta-actual)
  - [Hallazgos detallados](#hallazgos-detallados-problema-2)
  - [Causa raíz](#causa-raíz-problema-2)
  - [Archivos y líneas responsables](#archivos-y-líneas-responsables-problema-2)
- [Soluciones propuestas](#soluciones-propuestas)
- [Plan de implementación](#plan-de-implementación)
- [Riesgos y verificación](#riesgos-y-verificación)

---

## RESUMEN EJECUTIVO

Se identificaron **5 hallazgos** (2 críticos, 2 altos, 1 medio):

| # | Problema | Severidad | Causa raíz |
|---|---|---|---|
| H1 | Nota nueva no aparece visible en la lista tras crearla | 🔴 **Crítico** | `_searchQuery` persiste entre navegaciones y filtra la nota nueva si no coincide |
| H2 | `sort()` en `build()` solo ordena por pinned, sin garantía de orden secundario | 🔴 **Crítico** | El orden `created_at DESC` depende de que `_notes` ya venga ordenado desde SQLite. Cualquier mutación intermedia lo rompe. |
| H3 | Tarjetas con contenido largo crecen sin límite | 🟠 **Alto** | `contentLines = note.content.split('\n').length` cuenta saltos de línea, no líneas visuales. Un párrafo largo sin saltos → `showFull=true` → `maxLines=null` → tarjeta infinita |
| H4 | Tarjetas sin altura fija ni constraint | 🟠 **Alto** | `Card` sin `height`, `constraints` ni `IntrinsicHeight` controlada. El contenido define la altura |
| H5 | `_filteredNotes` no se recalcula al salir de búsqueda si `_searchQuery` queda vacío | 🟡 **Medio** | `_clearSearch()` limpia `_searchQuery` y `_filteredNotes`, pero otras rutas (togglePinned, delete) recalculan `_filteredNotes` incluso sin búsqueda activa |

---

## PROBLEMA 1 — ORDEN INCORRECTO DE LAS NOTAS

### Flujo completo de creación de nota

Para encontrar dónde se rompe el orden, trazamos cada paso desde que el usuario presiona el FAB hasta que la nota aparece en pantalla:

```
PASO 0 — HomePage.build() renderiza FAB
  └─ Scaffold.floatingActionButton.onPressed = () async {
       await Navigator.push(context, NoteEditorPage);
       ...
     }

PASO 1 — NoteEditorPage.initState()
  └─ _initControllers()
       └─ nextNum = StorageService.getNextNoteNumber()
       └─ titleController.text = 'NOTA{nextNum}'
       └─ _createdAt = DateTime.now().toIso8601String()

PASO 2 — Usuario escribe contenido y presiona "Guardar"
  └─ saveNote()
       ├─ final now = DateTime.now().toIso8601String()
       ├─ newNote = Note(title: ..., content: ..., createdAt: now)
       ├─ savedNote = StorageService.addNote(newNote)
       │    ├─ SQLite INSERT → genera localId
       │    ├─ _syncNoteToCloudBackground()  ← fire & forget
       │    └─ RETURN noteWithId
       └─ Navigator.pushReplacement(context, NoteReaderPage(note: savedNote))

PASO 3 — Usuario lee la nota en NoteReaderPage y presiona back

PASO 4 — HomePage retoma el callback del FAB
  └─ Navigator.push() COMPLETA
  └─ final notes = await StorageService.getNotes()
       └─ SQLite SELECT ... ORDER BY created_at DESC
  └─ setState(() { _notes = notes; ... })
       └─ Nota guardada con created_at = now → DEBERÍA SER LA PRIMERA

PASO 5 — HomePage.build()
  └─ filteredNotes = _notes.toList()
  └─ filteredNotes.sort((a, b) { ... })  ← solo por pinned
  └─ ListView.builder(itemCount: displayNotes.length, ...)
```

### Hallazgos detallados (Problema 1)

---

#### H1 — `_searchQuery` persiste y oculta la nota nueva

**Evidencia — `home_page.dart`, FAB callback (línea ~626):**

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
        if (_searchQuery.isNotEmpty) {          // ← AQUÍ
          _filteredNotes = notes
              .where((note) =>
                  note.title.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ) ||
                  note.content.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ))
              .toList();
        }
      });
    },
  ),
),
```

**Problema:** Si `_searchQuery` no está vacío (el usuario había buscado antes de crear la nota), el `setState` actualiza `_filteredNotes` con un filtro sobre las notas actuales. Si la nota nueva **no coincide** con el término de búsqueda, no aparecerá en `_filteredNotes`. Pero en `build()`:

```dart
if (_showPinnedOnly) {
  filteredNotes = _notes.where(...).toList();
} else if (isSearching) {       // ← _searchQuery.isNotEmpty → TRUE
  filteredNotes = _filteredNotes; // ← NO contiene la nota nueva
}
```

La nota nueva existe en `_notes` y en SQLite, pero **no se muestra** porque `_filteredNotes` la filtró. Al buscar explícitamente por su título, aparece ("al buscarla sí aparece").

**Gravedad:** 🔴 **Crítico** — El usuario cree que la nota no se guardó.

**Línea exacta:** `home_page.dart`, FAB `onPressed` (~línea 635)

---

#### H2 — `sort()` solo ordena por pinned status

**Evidencia — `home_page.dart`, `build()` (línea ~380):**

```dart
// Ordenar: favoritos primero
filteredNotes.sort((a, b) {
  if (a.isPinned && !b.isPinned) return -1;
  if (!a.isPinned && b.isPinned) return 1;
  return 0;   // ← No ordena por fecha dentro del mismo grupo
});
```

**Problema:** El `sort` retorna `0` para notas con el mismo pinned status. Esto **depende de que el orden original de `_notes`** (proveniente de SQLite `ORDER BY created_at DESC`) se preserve. Dart's `List.sort` es estable (TimSort), por lo que en teoría el orden original se mantiene. Sin embargo:

1. **Cualquier mutación intermedia** a `_notes` que no respete `created_at DESC` rompe el orden visual.
2. **`_notes.toList()`** es una shallow copy — los objetos Note son los mismos.
3. **`_filteredNotes`** puede venir de `StorageService.searchNotes()` que también ordena por `created_at DESC`, pero no hay garantía explícita de que todas las fuentes mantengan el mismo orden.

**Gravedad:** 🔴 **Crítico** — El orden visual es frágil. Cualquier cambio en las fuentes de datos puede producir posiciones incorrectas.

**Línea exacta:** `home_page.dart`, `build()` ~líneas 468-474

---

#### H3 — `_loadInitialData()` puede modificar `_notes` después de que el usuario cree una nota

Este riesgo está **mitigado** desde Incidencia 4 (secuencia `await` con `_loadInitialData()`), pero es importante documentarlo. Si el usuario presiona el FAB antes de que `_loadInitialData()` termine (posible porque el FAB se renderiza aunque `_isLoading = true`), la sincronización desde cloud podría insertar notas con `createdAt` posterior a la nota recién creada, desplazándola hacia abajo.

**Gravedad:** 🟡 **Medio** — Baja probabilidad pero impacto alto.

---

## PROBLEMA 2 — TARJETAS DE TAMAÑO INCONSISTENTE

### Anatomía de la tarjeta actual

Cada tarjeta en el `ListView.builder` está compuesta por:

```
┌──────────────────────────────────────┐
│ ┃  [Título]              [⭐ Favorito]│
│ ┃                                    │
│ ┃  [Contenido de la nota...          │  ← SIN límite de altura
│ ┃   puede ser muy largo              │     si showFull = true
│ ┃   y la tarjeta crece               │
│ ┃   sin control...                   │
│ ┃   ...                              │
│ ┃   ...                              │
│ ┃   ...                              │
│ ┃   ...                              │
│ ┃  ]                                 │
│ ┃  🕐 17/07/2026 14:30               │
└──────────────────────────────────────┘
```

### Hallazgos detallados (Problema 2)

---

#### H4 — `showFull` usa `split('\n').length` en lugar de líneas visuales

**Evidencia — `home_page.dart`, ListView itemBuilder (línea ~510):**

```dart
final contentLines = note.content.split('\n').length;
final showFull = contentLines <= 2;

// ...

Text(
  note.content,
  maxLines: showFull ? null : 2,  // ← null = SIN LÍMITE
  overflow: showFull
      ? TextOverflow.visible       // ← visible = SIN CORTE
      : TextOverflow.ellipsis,
),
```

**Problema:** `note.content.split('\n').length` cuenta el número de saltos de línea explícitos (`\n`). Una nota con un solo párrafo largo (ej. 500 caracteres seguidos) tiene `contentLines = 1`, por lo que `showFull = true`. Esto activa `maxLines: null` y `TextOverflow.visible`, mostrando TODO el contenido sin límite.

**Ejemplo concreto:**

| Contenido | `split('\n').length` | `showFull` | Comportamiento |
|---|---|---|---|
| `"Hola mundo"` | 1 | true | ✅ Correcto (texto corto) |
| `"Línea 1\nLínea 2"` | 2 | true | ✅ Correcto (2 líneas) |
| `"Línea 1\nLínea 2\nLínea 3"` | 3 | false | ✅ Correcto (corta a 2 líneas) |
| `"Texto muy largo sin saltos... (300 chars)"` | 1 | true | 🔴 **Tarjeta se estira hasta mostrar todo** |

**Gravedad:** 🟠 **Alto** — Rompe completamente el diseño visual del Home.

**Línea exacta:** `home_page.dart`, `itemBuilder` ~líneas 510-520

---

#### H5 — Card sin constraints de altura

**Evidencia — `home_page.dart`, ListView itemBuilder (línea ~500):**

```dart
child: Card(
  margin: const EdgeInsets.only(bottom: 12),
  child: InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => _navigateToNote(note),
    onLongPress: () => _showNoteOptions(context, note),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(width: 4, height: 60, ...),  // ← 60px fijo (no constraint)
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título + Favorito
                // Contenido ← crece sin control si showFull
                // Fecha
              ],
            ),
          ),
        ],
      ),
    ),
  ),
),
```

**Problema:** No hay ningún constraint de altura (`height`, `constraints: BoxConstraints`, `IntrinsicHeight` ni `SizedBox`) que limite el crecimiento vertical de la tarjeta. La altura la define completamente el contenido.

**Gravedad:** 🟠 **Alto** — Amplifica el efecto de H4.

**Línea exacta:** `home_page.dart`, `Card` ~línea 493

---

## CAUSA RAÍZ (PROBLEMA 1)

**Hay dos causas independientes:**

1. **`_searchQuery` persiste entre navegaciones** (H1): El FAB callback recalcula `_filteredNotes` filtrando por `_searchQuery`. Si la nota nueva no coincide con el término de búsqueda previo, la nota no se muestra visualmente aunque existe en SQLite.

2. **`sort()` no define orden secundario** (H2): El sort en `build()` solo separa pinned de no-pinned. Dentro de cada grupo, el orden depende enteramente de que `_notes` llegue ordenado por `created_at DESC` desde SQLite. Si alguna operación intermedia modifica `_notes` sin respetar ese orden, el resultado visual es incorrecto.

## CAUSA RAÍZ (PROBLEMA 2)

**El indicador `showFull` usa `split('\n').length`** (H4) que cuenta saltos de línea literales en lugar de líneas visuales renderizadas. Una nota con un solo párrafo largo (sin `\n`) no tiene límite de visualización. Combinado con la ausencia de constraints de altura (H5), la tarjeta crece indefinidamente.

---

## SOLUCIONES PROPUESTAS

### Solución 1 — Limpiar `_searchQuery` al regresar del editor (H1)

En el callback del FAB, forzar la limpieza de `_searchQuery` al regresar de crear una nota:

```dart
onPressed: () async {
  await Navigator.push(context, ...);
  _searchController.clear();              // ← Forzar limpieza
  _searchQuery = '';                       // ← Resetear estado
  _filteredNotes = [];                     // ← Limpiar filtros
  final notes = await StorageService.getNotes();
  setState(() { _notes = notes; });
},
```

**Impacto:** El usuario ve todas las notas al regresar, incluida la nueva. La experiencia es más predecible.

### Solución 2 — `sort()` con orden secundario explícito por `createdAt` (H2)

Modificar el sort para que dentro del mismo pinned status ordene por fecha:

```dart
filteredNotes.sort((a, b) {
  if (a.isPinned && !b.isPinned) return -1;
  if (!a.isPinned && b.isPinned) return 1;
  // Orden secundario: más recientes primero
  final dateA = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
  final dateB = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
  return dateB.compareTo(dateA);
});
```

**Impacto:** El orden visual es determinístico independientemente del orden de `_notes`. Elimina la dependencia frágil del orden de SQLite.

### Solución 3 — Límite fijo de líneas + "Leer más" (H4)

Reemplazar la lógica `showFull` por un límite fijo de líneas (2 o 3):

```dart
child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    // ... título ...
    const SizedBox(height: 12),
    Text(
      note.content,
      style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.4),
      maxLines: 2,                                     // ← Siempre 2 líneas máximo
      overflow: TextOverflow.ellipsis,                  // ← Siempre cortar
    ),
    if (note.content.length > 100) ...[
      const SizedBox(height: 4),
      GestureDetector(
        onTap: () => _navigateToNote(note),
        child: Text(
          'Leer más →',
          style: TextStyle(
            fontSize: 12,
            color: _appColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
    const SizedBox(height: 12),
    // ... fecha ...
  ],
),
```

**Impacto:** Todas las tarjetas tienen exactamente la misma altura base. Las notas largas muestran un enlace "Leer más →". No se expande la tarjeta, no se rompe el layout.

### Solución 4 — Eliminar `note_card.dart` (código no usado)

El archivo `note_card.dart` no se importa en ningún lado — el Card se construye inline en `build()`. Eliminar este archivo para mantener el códigobase limpio. Opcional: si se refactoriza el Card a un widget separado, usar `note_card.dart` como base.

---

## PLAN DE IMPLEMENTACIÓN

| Paso | Cambio | Archivo | Líneas | Impacto |
|---|---|---|---|---|
| 1 | Limpiar `_searchController` + `_searchQuery` + `_filteredNotes` al regresar del editor | `home_page.dart` | ~3 | H1 resuelto |
| 2 | Agregar orden secundario por `createdAt` en `sort()` | `home_page.dart` | ~3 | H2 resuelto |
| 3 | Reemplazar `showFull` por `maxLines: 2` + "Leer más →" condicional | `home_page.dart` | ~12 | H4 + H5 resueltos |
| 4 | Opcional: eliminar `note_card.dart` si no se usa | `note_card.dart` | eliminar archivo | H6 (limpieza) |

### Orden de implementación

1. **Paso 1 y 2** (H1 + H2): 2 modificaciones en `home_page.dart`, 0 riesgo de regresión
2. **Paso 3** (H4 + H5): 1 modificación en `home_page.dart`, riesgo bajo (solo cambia visual)
3. **Paso 4**: Limpieza opcional

---

## RIESGOS Y VERIFICACIÓN

### Riesgos de la implementación

| Riesgo | Probabilidad | Mitigación |
|---|---|---|
| El "Leer más →" puede no ser lo suficientemente visible | Baja | Usar color de la app + negrita |
| Eliminar `showFull` puede ocultar notas MUY cortas (1 línea) | Baja | `maxLines: 2` muestra hasta 2 líneas, suficiente |
| `_searchController.clear()` puede eliminar una búsqueda activa | Baja | Es el comportamiento deseado — al crear nota se vuelve a la lista completa |

### Verificación post-implementación

- [ ] Crear nota con búsqueda activa → debe aparecer al regresar
- [ ] Crear 5 notas → orden correcto (pinned primero, luego por fecha descendente)
- [ ] Nota con 1 párrafo largo → tarjeta de altura normal con "Leer más →"
- [ ] Nota anclada → aparece primero
- [ ] Desanclar nota → vuelve a su posición por fecha
- [ ] `dart analyze` sin errores
- [ ] Offline: crear nota sin internet → aparece correctamente al volver

---

## ARCHIVOS AFECTADOS

| Archivo | Líneas afectadas | Cambio |
|---|---|---|
| `notas/lib/screens/home_page.dart` | ~468-474, ~510-520, ~626-635 | Múltiples (ver plan) |
| `notas/lib/widgets/note_card.dart` | Todo el archivo | Opcional: eliminar (no usado) |

---

*Documento generado el 17 de julio de 2026 por auditoría forense automatizada.*
