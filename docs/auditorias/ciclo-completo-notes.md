# 🔬 AUDITORÍA — CICLO COMPLETO DE `_notes`

> **Objetivo:** Identificar todos los lugares donde `_notes` cambia, se reemplaza, se ordena o se reconstruye.  
> Trazar el diagrama cronológico desde que el usuario guarda una nota hasta que `ListView.builder` recibe la lista definitiva.  
> Determinar qué fuente tiene la última palabra y por qué una nota nueva puede terminar en una posición inesperada.

---

## 1. TODAS LAS ASIGNACIONES A `_notes`

Se encontraron **13 puntos de asignación** en `home_page.dart`. Ninguno usa mutación parcial (`.add()`, `.remove()`, `.insert()`). Todos reemplazan la lista completa:

| # | Línea | Método | Fuente de datos | Gatillado por |
|---|---|---|---|---|
| 0 | 183 | `_notes = []` | Ninguna (vacío) | `initState()` — estado inicial |
| 1 | 225 | `_notes = notes` | `StorageService.getNotes()` → SQLite `ORDER BY created_at DESC` | `_loadInitialData()` — primera carga |
| 2 | 251 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_syncPendingNotes()` |
| 3 | 271 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_syncFromCloud()` |
| 4 | 293 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_handleSharedText()` |
| 5 | 325 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_initializeScroll()` (código muerto) |
| 6 | 400 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_togglePinNote()` |
| 7 | 502 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_deleteNote()` |
| 8 | 532 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_navigateToScanner()` (1ra recarga) |
| 9 | 557 | `_notes = updatedNotes` | `StorageService.getNotes()` → SQLite | `_navigateToScanner()` (2da recarga) |
| 10 | 593 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `_navigateToNote()` (volver del visor) |
| 11 | 1232 | `_notes = notes` | `StorageService.getNotes()` → SQLite | **FAB `onPressed`** — crear nota |
| 12 | 1431 | `_notes = notes` | `StorageService.getNotes()` → SQLite | `RefreshIndicator.onRefresh` |

**Patrón:** Las 13 asignaciones obtienen datos de `StorageService.getNotes()` que consulta SQLite con `ORDER BY created_at DESC`. No hay una fuente diferente. Todas traen el mismo orden desde SQLite.

---

## 2. DIAGRAMA CRONOLÓGICO: CREAR NOTA NUEVA

```
T=0ms   Usuario presiona FAB (+)
          │
T=0ms   FAB.onPressed() INICIA
          │
T=0ms   await Navigator.push(context, NoteEditorPage)
          │
          ▼
T=10ms  NoteEditorPage.initState()
          ├─ _createdAt = DateTime.now().toIso8601String()
          ├─ titleController.text = 'NOTA003'
          └─ build() → editor listo
          │
T=30s   Usuario escribe y presiona "Guardar"
          │
T=30s   NoteEditorPage.saveNote()
          ├─ now = DateTime.now().toIso8601String()   ← TIMESTAMP DE CREACIÓN
          ├─ newNote = Note(createdAt: now, ...)
          ├─ StorageService.addNote(newNote)
          │    ├─ SQLite INSERT (id asignado)
          │    ├─ _syncNoteToCloudBackground()  ← fire & forget
          │    └─ RETURN noteWithId
          └─ Navigator.pushReplacement(context, NoteReaderPage)
          │
T=31s   NoteReaderPage.mostrar nota
          │
T=45s   Usuario lee la nota y presiona back
          │
          ▼
T=45s   NoteReaderPage POP → el stack vuelve a HomePage
          │  (NoteEditorPage fue reemplazado, no está en el stack)
          │
T=45s   FAB.onPressed() CONTINÚA (Navigator.push retornó)
          │
T=45s   ╔══════════════════════════════════════════════════╗
          ║  PASO CRÍTICO: _notes se reemplaza AQUÍ        ║
          ╚══════════════════════════════════════════════════╝
          │
T=45s   final notes = await StorageService.getNotes()
          ├─ _dbHelper.getNotesByUser(user.uid)
          ├─ SQLite: SELECT * FROM notes WHERE user_id=? ORDER BY created_at DESC
          ├─ La nueva nota TIENE el created_at más reciente
          └─ notes = [NOTA003, NOTA002, NOTA001]  ← ORDEN CORRECTO
          │
T=46s   ╔══════════════════════════════════════════════════╗
          ║  PRIMER FILTRO: _searchQuery                   ║
          ╚══════════════════════════════════════════════════╝
          │
T=46s   IF (_searchQuery.isNotEmpty) {
          // SOLO si el usuario había buscado antes
          _filteredNotes = notes.where(
            note.title.contains(_searchQuery) ||
            note.content.contains(_searchQuery)
          ).toList();
        }
          │
T=46s   setState(() { _notes = notes; ... })
          │
          ▼
T=46s   HomePage.build() RE-RENDER
          │
T=46s   ╔══════════════════════════════════════════════════╗
          ║  SEGUNDO FILTRO: build()                       ║
          ╚══════════════════════════════════════════════════╝
          │
T=46s   List<Note> filteredNotes;
        if (_showPinnedOnly) {
          filteredNotes = _notes.where((n) => n.isPinned).toList();
        } else if (isSearching) {    ← _searchQuery.isNotEmpty
          filteredNotes = _filteredNotes;  ← PUEDE NO TENER la nota nueva
        } else {
          filteredNotes = _notes.toList();
        }
          │
T=46s   filteredNotes.sort((a, b) {
          // SOLO ordena por pinned status
          // NO ordena por fecha dentro del mismo grupo
          if (a.isPinned && !b.isPinned) return -1;
          if (!a.isPinned && b.isPinned) return 1;
          return 0;
        });
          │
          ▼
T=46s   ListView.builder(itemCount: displayNotes.length, itemBuilder: ...)
          └─ Renderiza las tarjetas
```

---

## 3. ¿QUIÉN TIENE LA ÚLTIMA PALABRA?

**Siempre `build()`** tiene la última palabra. El flujo es:

```
SQLite (ORDER BY created_at DESC)
    → StorageService.getNotes()
        → _notes = notes (setState)
            → build()
                → Aplica 3 filtros sucesivos:

                   1. _showPinnedOnly? → filtra solo pinned
                   2. isSearching? → usa _filteredNotes (NO _notes)
                   3. sort() → solo por pinned status, no por fecha

                → filteredNotes (lista definitiva)
                    → ListView.builder(itemCount: displayNotes.length)
```

**El orden final lo determina `sort()` en `build()`**, que solo distingue entre pinned y no-pinned. Dentro de cada grupo, el orden que sobrevive es el que traía la lista de entrada:
- Sin búsqueda: `_notes.toList()` → orden de SQLite (`created_at DESC`)
- Con búsqueda: `_filteredNotes` → orden de SQLite
- Solo pinned: `_notes.where(pinned).toList()` → orden de SQLite filtrado

---

## 4. ¿POR QUÉ UNA NOTA NUEVA PUEDE TERMINAR EN POSICIÓN INESPERADA?

### Escenario A: Búsqueda activa al crear nota ← 🔴 CAUSA RAÍZ

**Secuencia:**
1. Usuario busca "receta"
2. `_searchQuery = "receta"`, `_filteredNotes = [notas que contienen "receta"]`
3. Usuario presiona FAB → NoteEditorPage
4. Crea nota "Lista de compras" (NO contiene "receta")
5. Vuelve al Home
6. `FAB.onPressed`: `_notes = [NOTA_COMPRAS, NOTA_RECETA1, ...]` ← correcto
7. `_searchQuery.isNotEmpty == true` → recalcula `_filteredNotes`
8. "Lista de compras" NO contiene "receta" → NO está en `_filteredNotes`
9. `build()`: `isSearching == true` → `filteredNotes = _filteredNotes`
10. **"Lista de compras" NO APARECE**

**Diagnóstico:** La nota existe en `_notes` y en SQLite. Pero `build()` usa `_filteredNotes`, no `_notes`, cuando `isSearching == true`.

### Escenario B: Sin búsqueda activa ← OCURRE CORRECTAMENTE

1. `_searchQuery = ""`, `_filteredNotes = []`
2. FAB.onPressed: `_notes = [NOTA_NUEVA, NOTA_ANTIGUA1, ...]`
3. `build()`: `isSearching == false` → `filteredNotes = _notes.toList()`
4. `sort()`: separa pinned/no-pinned (returns 0 dentro del mismo grupo)
5. Nota nueva → primera entre no-pinned (el orden de SQLite se preserva porque `List.sort` es estable)
6. **CORRECTO** ✅

### Escenario C: Sin búsqueda, pero con notas pinned

1. `_notes = [PINNED_A, PINNED_B, NOTA_NUEVA, NOTA_ANTIGUA1]`
2. `filteredNotes = _notes.toList()` → mismo orden
3. `sort()`: PINNED_A y PINNED_B al principio. `NOTA_NUEVA` y `NOTA_ANTIGUA1` mantienen orden original.
4. Resultado: `[PINNED_B, PINNED_A, NOTA_NUEVA, NOTA_ANTIGUA1]`

**Nota:** `sorted()` es estable pero retorna 0 para pinned vs pinned y no-pinned vs no-pinned. El orden entre pinned (y entre no-pinned) depende enteramente del orden de entrada. Si alguna operación invirtiera el orden de `_notes`, se reflejaría aquí.

---

## 5. ÁRBOL DE DECISIÓN EN `build()`

```
build()
  │
  ├─ ¿_showPinnedOnly == true?
  │     YES → filteredNotes = _notes.where(isPinned).toList()
  │
  ├─ ¿isSearching == true? (aka _searchQuery.isNotEmpty)
  │     YES → filteredNotes = _filteredNotes     ← PELIGRO: puede estar desactualizada
  │
  └─ NO (default)
        → filteredNotes = _notes.toList()
  │
  └─ sort() (solo por pinned status)
  │
  └─ ListView.builder(displayNotes) ← filteredNotes
```

El flujo muestra que `_filteredNotes` es una fuente **independiente** de `_notes`. Mientras `_notes` se actualiza SIEMPRE al regresar de cualquier operación, `_filteredNotes` SOLO se actualiza condicionalmente (cuando `_searchQuery.isNotEmpty`). Si `_searchQuery` persiste entre operaciones y la nota nueva no coincide, la divergencia entre `_notes` y `_filteredNotes` produce el bug visual.

---

## 6. MAPA COMPLETO DE DEPENDENCIAS

```
initState()
  └─ _loadInitialData()
       ├─ syncPendingNotes()
       ├─ syncFromCloud()
       └─ _notes = StorageService.getNotes()   ← #1

_syncPendingNotes() (dead code)
  └─ _notes = StorageService.getNotes()         ← #2

_syncFromCloud() (dead code)
  └─ _notes = StorageService.getNotes()         ← #3

_handleSharedText()
  └─ _notes = StorageService.getNotes()         ← #4

_togglePinNote()
  └─ _notes = StorageService.getNotes()         ← #6
  └─ _filteredNotes = recalcula si search      ← condicional

_deleteNote()
  └─ _notes = StorageService.getNotes()         ← #7
  └─ _filteredNotes = recalcula si search      ← condicional

_navigateToScanner() (QR)
  ├─ _notes = StorageService.getNotes()         ← #8
  └─ _notes = StorageService.getNotes()         ← #9
  └─ _filteredNotes = recalcula si search      ← condicional

_navigateToNote()
  ├─ _notes = StorageService.getNotes()         ← #10
  └─ _filteredNotes = recalcula si search      ← condicional

FAB.onPressed() (crear nota) ← CASO PRINCIPAL
  ├─ _notes = StorageService.getNotes()         ← #11 ← ÚLTIMA PALABRA
  └─ _filteredNotes = recalcula si search      ← condicional

RefreshIndicator.onRefresh()
  └─ _notes = StorageService.getNotes()         ← #12
  └─ _filteredNotes = recalcula si search      ← condicional
```

---

## 7. CONCLUSIÓN

### Causa raíz confirmada

**`_searchQuery` persiste entre navegaciones.** Cuando el usuario busca algo y luego crea una nota, al regresar:

1. `_notes` se actualiza correctamente con la nota nueva (desde SQLite) ✅
2. `_filteredNotes` se recalcula filtrando por `_searchQuery` anterior ❌
3. Si la nota nueva no coincide con la búsqueda, `_filteredNotes` **no la contiene** ❌
4. `build()` usa `_filteredNotes` porque `isSearching == true` ❌
5. La nota nueva **desaparece** de la vista ❌
6. Pero existe en SQLite → al buscar por su título, aparece ✅

### Fragmento exacto responsable

```dart
// home_page.dart, FAB onPressed
floatingActionButton: SafeArea(
  child: FloatingActionButton(
    onPressed: () async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const NoteEditorPage()));
      final notes = await StorageService.getNotes();
      setState(() {
        _notes = notes;
        if (_searchQuery.isNotEmpty) {  // ← CONDICIÓN QUE CAUSA EL BUG
          _filteredNotes = notes.where(...).toList();
        }
      });
    },
  ),
),
```

Y en `build()`:

```dart
} else if (isSearching) {
  filteredNotes = _filteredNotes;  // ← USA _filteredNotes, NO _notes
}
```

### Solución (no implementada aún)

En el FAB callback, forzar `_searchQuery = ''` y `_filteredNotes = []` al regresar, para que `build()` caiga en el caso `else { filteredNotes = _notes.toList(); }` y muestre la lista completa con la nota nueva al inicio.
