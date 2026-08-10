# 🔧 Arreglo del Autoguardado — NoteEditorPage

**Fecha:** 28 de julio de 2026
**Estado:** ✅ Resuelto
**Archivos modificados:** `lib/screens/note_editor_page.dart`, `lib/live_notes/detectors/shopping_detector.dart`

---

## Bugs Encontrados y Soluciones

### Bug #1 — Reader no se actualizaba tras auto-save (CAUSA RAÍZ)

**Síntoma:** El usuario editaba una nota existente, escribía, y al volver al Reader veía los datos viejos. Parecía que el auto-save "no funcionaba".

**Causa raíz:** El timer de auto-save (cada 3s) sí guardaba en SQLite correctamente. Pero:

1. El timer ejecutaba `_performAutoSave()` → guardaba en SQLite → limpiaba `_hasUnsavedChanges = false`
2. Cuando el usuario presionaba "Volver", el flag `_hasUnsavedChanges` ya era `false`
3. El botón Back llamaba `Navigator.pop(context, **null**)` — sin pasar la nota como resultado
4. El Reader recibía `null` → no actualizaba `_note` → mostraba datos viejos
5. El usuario creía que el auto-save no había funcionado

**Solución:**

Se creó el método `_buildCurrentNote()` que construye una `Note` desde los controladores actuales (titleController, contentController). Tanto el botón Back como el PopScope ahora **SIEMPRE** retornan la nota actual al Reader:

```dart
// Antes (BUG):
Navigator.pop(context);  // Sin resultado → Reader recibe null

// Después (FIX):
final currentNote = _buildCurrentNote();
Navigator.pop(context, currentNote);  // Reader recibe la nota actualizada
```

Además, `_buildCurrentNote()` solo actualiza `updatedAt` si realmente hubo cambios (`_hasUnsavedChanges == true`), para no modificar la fecha si el auto-save periódico ya la actualizó en SQLite.

### Bug #2 — contentHash desactualizado

**Síntoma:** Después de editar una nota, el `contentHash` (SHA-256 del contenido) no se recalculaba, quedando desactualizado. Esto impedía la detección correcta de duplicados vía QR.

**Causa raíz:** `_performAutoSave()` y `saveNote()` usaban `widget.note!.copyWith()` que preservaba el `contentHash` original sin recalcularlo.

**Solución:** Se agregó `contentHash: QrUtils.computeHash(content)` en cada `copyWith` y en el constructor de notas nuevas:

```dart
final savedNote = widget.note!.copyWith(
  title: title.isEmpty ? widget.note!.title : title,
  content: content,
  updatedAt: now,
  contentHash: QrUtils.computeHash(content),  // ← NUEVO: hash fresco
);
```

### Bug #3 — Memory leak: listeners no removidos

**Síntoma:** Los listeners `_markUnsaved` en los controladores de texto no se removían al hacer `dispose()`.

**Solución:** Se agregaron:
```dart
contentController.removeListener(_markUnsaved);
titleController.removeListener(_markUnsaved);
```

Además, se agregó la limpieza del timer `_saveIndicatorTimer` en `dispose()`.

### Bug #4 — Flag reseteado sin guardar en notas nuevas

**Síntoma:** En notas nuevas, `_hasUnsavedChanges` se reseteaba a `false` aunque no se hubiera guardado nada.

**Solución:** `_performAutoSave()` ahora solo resetea `_hasUnsavedChanges` cuando `isEditing` es `true` (es decir, solo para notas existentes que sí se guardaron).

### Bug #5 — Falsos positivos en ShoppingDetector con direcciones

**Síntoma:** Una dirección como "Mz 17 Villa 4" era detectada como un item de compras ("Mz 17 Villa" con precio 4.00).

**Causa raíz:** El ShoppingDetector interpreta cualquier línea con formato `Texto Número` como un producto con precio. Las direcciones tienen números que parecen precios.

**Solución:** Se agregó un filtro de palabras clave de direcciones (`_addressKeywords`) en el ShoppingDetector. Si una línea contiene palabras como `mz`, `villa`, `calle`, `casa`, `lote`, `no`, etc., se omite completamente del análisis de compras:

```dart
static const _addressKeywords = {
  'mz', 'villa', 'calle', 'casa', 'lote', 'no', 'nro',
  'av', 'avenida', 'col', 'colonia', 'fracc', 'priv',
  'depto', 'edif', 'km', 'esq', 'int', 'piso',
  'departamento', 'edificio', 'manzana', 'residencial',
  'condominio', 'conjunto', 'unidad',
};
```

---

## Nuevo Indicador Visual de Auto-Save

Se agregó un indicador animado en el header del editor con 3 estados:

| Estado | Visual | Qué ocurre |
|---|---|---|
| `unsaved` | 🔵 Puntito brillante (`colorScheme.primary`) | Aparece cuando el usuario escribe |
| `saved` | ✅ Checkmark (`colorScheme.primary` con `onPrimary`) | Aparece 1.5s cuando el auto-save completa |
| `none` | — | Desaparece tras el checkmark |

El indicador usa `AnimatedSwitcher` con transición `ScaleTransition + FadeTransition` (200ms). El timer de 1.5s del checkmark verifica que el estado siga siendo `saved` antes de ocultarse, para no sobreescribir el estado `unsaved` si el usuario siguió escribiendo.

---

## Archivos Modificados

| Archivo | Cambios |
|---|---|
| `lib/screens/note_editor_page.dart` | `_buildCurrentNote()`, retorno siempre al Reader, contentHash fresco, listeners cleanup, indicador visual, debug logging |
| `lib/live_notes/detectors/shopping_detector.dart` | Filtro de direcciones (`_addressKeywords`, `_looksLikeAddress`) |

---

*Documentación generada el 28 de julio de 2026.*
