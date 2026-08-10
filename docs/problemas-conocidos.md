# Problemas Conocidos

## 🟡 Críticos / Funcionales

### 1. Sincronización destructiva

`syncFromCloud()` **borra todas las notas locales del usuario** y las reemplaza con las del cloud.

```dart
// En StorageService.syncFromCloud():
await _dbHelper.clearUserNotes(user.uid);  // ← Borra todo
for (final note in cloudNotes) {
  await _dbHelper.insert(localNote);        // ← Reinserta del cloud
}
```

**Riesgo:** Si hay notas locales que no se subieron (por error de red, etc.), se pierden.

**Mitigación actual:** Se ejecuta `syncPendingNotes()` antes de `syncFromCloud()`, pero no es una operación atómica.

**Sugerencia:** Implementar merge en lugar de reemplazo, o al menos confirmar antes de limpiar.

---

### 2. Sin manejo de conflictos

Si se edita la misma nota en dos dispositivos, **gana el último que sube**. No hay:
- Versionado de documentos
- Merge automático
- Detección de conflictos
- Historial de versiones

**Sugerencia:** Usar `serverTimestamp` de Firestore y comparar `updatedAt` antes de sobrescribir.

---

### 3. Sin modo oscuro

La app solo usa `Brightness.light`. No hay opción para tema oscuro.

**Impacto:** Usuarios que prefieren tema oscuro o lo usan por accesibilidad no tienen alternativa.

**Archivo relevante:** `lib/theme/app_theme.dart`

---

## 🟡 UX / Visuales

### 4. Note Player limitado a 500 caracteres

El botón de reproducción se deshabilita si el texto supera 500 caracteres:

```dart
final isTextTooLong = _note.content.length > 500;
```

**Problema:** El límite es arbitrario. Textos más largos podrían funcionar con ajustes en la velocidad y tamaño de fuente.

**Archivo relevante:** `lib/screens/note_reader_page.dart`

---

### 5. Sin feedback de estado de sincronización

El usuario **no sabe** si una nota está:
- ✅ Sincronizada (`synced`)
- ⏳ Pendiente de subir (`pending`)
- 📱 Solo local (`local`)

No hay indicador visual del `syncStatus` en las tarjetas.

---

### 6. Historial de deshacer limitado

Solo 5 cambios en el historial de pegados. No hay Ctrl+Z general para cualquier edición del contenido.

**Archivo relevante:** `lib/screens/note_editor_page.dart`

```dart
static const int _maxHistory = 5;
```

---

### 7. Tamaño de letra no persistente

El tamaño de letra seleccionado en `NoteReaderPage` no se guarda entre sesiones. Cada vez que se abre una nota, se calcula según la longitud del texto.

---

### 8. Scroll en HomePage puede perder posición

Al regresar de una nota, la restauración del scroll puede fallar si la lista se reconstruye antes de que el ScrollController esté listo.

---

## 🟡 Técnicos

### 9. Filtro client-side en Firestore

`FirestoreService.searchNotes()` descarga **todas** las notas y filtra en el cliente:

```dart
final allNotes = await getNotes();  // Descarga todo
return allNotes.where((note) => ...).toList();  // Filtra en cliente
```

**Problema:** Ineficiente con muchas notas (>100). Consume datos y memoria innecesariamente.

**Alternativas:** Usar Algolia, Typesense, o Firebase Extensions para búsqueda de texto completo.

---

### 10. Sin paginación / lazy loading

`StorageService.getNotes()` siempre carga todas las notas de una vez.

**Problema:** Con muchas notas (>100-200), el rendimiento se degrada y la UI tarda en cargar.

**Sugerencia:** Implementar paginación con LIMIT/OFFSET en SQLite y lazy loading en la UI.

---

### 11. Widget `NoteCard` no utilizado

El archivo `lib/widgets/note_card.dart` existe pero **no se usa en ninguna parte** del código. Las tarjetas se construyen directamente en `HomePage`.

```dart
// Este archivo existe pero no hay imports a él
import '../widgets/note_card.dart';  // No aparece en ningún screen
```

**Acción:** Considerar eliminar o refactorizar `HomePage` para usar el widget.

---

### 12. Manejo de errores básico

Todos los errores se manejan con `print()`:

```dart
try {
  // ...
} catch (e) {
  print('Error en X: $e');
  return null;
}
```

**Problemas:**
- No hay logging estructurado
- No hay reporte remoto de errores (Crashlytics, Sentry, etc.)
- Los errores silenciosos pueden ocultar bugs
- No hay diferenciación entre errores de red, de datos, o de lógica

---

### 13. Dependencia en `withValues(alpha:)`

El código usa `withValues(alpha:)` en varios lugares (e.g., `Colors.black.withValues(alpha: 0.08)`). Este método puede no estar disponible en versiones anteriores de Flutter.

**Archivos afectados:** Múltiples archivos en screens/ y theme/

---

### 14. Sin testing automatizado

No hay tests unitarios ni de widget en el proyecto. La única dependencia de testing es `flutter_test` (SDK), pero no hay archivos de test implementados.

---

## ✅ Resueltos

### 15. Teclado se escondía al abrir el editor (RESUELTO ✅)

**Síntoma:** Al abrir `NoteEditorPage`, el teclado aparecía brevemente y se escondía inmediatamente.

**Causa raíz:** El `requestFocus()` se ejecutaba durante la transición de ruta (220ms Fade+Scale). Los cambios de layout simultáneos (AnimatedSwitcher, FormattingToolbar, animations, setState) cerraban el teclado.

**Solución (4 fixes):**
1. Eliminar `AnimatedSwitcher` del `bottomNavigationBar`
2. `resizeToAvoidBottomInset: false` en Scaffold
3. Unificar title set + requestFocus en un solo postFrameCallback
4. ⭐ Retrasar `requestFocus` 300ms (después de la transición de ruta)

**Archivo:** `lib/screens/note_editor_page.dart`
**Documentación completa:** [docs/fix-teclado-editor.md](fix-teclado-editor.md)

---

### 16. Reader no mostraba checkboxes para listas implícitas (RESUELTO ✅)

**Síntoma:** En el Reader, las listas escritas en lenguaje natural (`"hacer ejercicio"`, `"ir al gym"`, etc.) no mostraban checkboxes.

**Causa raíz:** `_scanChecklistLines()` usaba `parseChecklistLine()` que solo reconoce formatos explícitos (`[ ]`, `☐`, `-`, `•`). Las líneas implícitas eran ignoradas.

**Solución:** `_scanChecklistLines()` ahora usa los resultados del `LiveNotesEngine` para mapear nombres de items detectados a líneas del texto. Si el engine detectó items implícitos, se matchean por nombre.

**Archivo:** `lib/screens/note_reader_page.dart`

---

### 17. Items desaparecían al marcar uno en el Reader (RESUELTO ✅)

**Síntoma:** Al marcar un checkbox en el Reader, los demás items desaparecían.

**Causa raíz:** `ChecklistDetector.detect()` devolvía **solo items explícitos** ignorando las líneas implícitas restantes. Al marcar un item implícito como `[x]`, el engine lo veía como explícito y descartaba los demás.

**Solución:** Detectar explícitos e implícitos por separado. Rastrear índices de líneas explícitas. Combinar ambos en el resultado final.

**Archivo:** `lib/live_notes/detectors/checklist_detector.dart`

---

### 18. Toggle fallaba para items implícitos en Reader (RESUELTO ✅)

**Síntoma:** Al tocar un checkbox implícito no pasaba nada.

**Causa raíz:** `_toggleChecklistReader()` tenía `if (parsed.$1 == null) return;` que abortaba silenciosamente porque `parseChecklistLine()` retorna null para texto plano.

**Solución:** Usar `info.item.isChecked` como fuente de verdad. Para implícitos: añadir `[x] ` al texto plano al marcar, o volver a texto plano al desmarcar.

**Archivo:** `lib/screens/note_reader_page.dart`

---

### 19. Auto-save no retornaba nota actualizada al Reader (RESUELTO ✅)

**Síntoma:** El auto-save guardaba en SQLite cada 3s, pero al volver al Reader se mostraban datos viejos.

**Causa raíz:** El botón Back llamaba `Navigator.pop(context, null)` porque `_hasUnsavedChanges` ya era `false` (el timer de auto-save lo había reseteado).

**Solución:** El botón Back y PopScope ahora **siempre** retornan `_buildCurrentNote()` al Reader.

**Archivo:** `lib/screens/note_editor_page.dart`
**Documentación completa:** [docs/auditorias/arreglo-autoguardado-editor.md](docs/auditorias/arreglo-autoguardado-editor.md)

---

### 20. contentHash desactualizado tras editar (RESUELTO ✅)

**Síntoma:** El SHA-256 del contenido no se recalculaba al guardar, quedando desactualizado.

**Solución:** Agregar `contentHash: QrUtils.computeHash(content)` en cada `copyWith()` del auto-save y en notas nuevas.

**Archivo:** `lib/screens/note_editor_page.dart`

---

## Resumen de Prioridades

| Prioridad | Problema | Esfuerzo estimado |
|---|---|---|
| 🔴 Alta | Sincronización destructiva (#1) | 1-2 días |
| 🔴 Alta | Sin manejo de conflictos (#2) | 2-3 días |
| 🟡 Media | Sin modo oscuro (#3) | 1 día |
| 🟡 Media | Feedback de sync (#5) | 0.5 días |
| 🟡 Media | Filtro client-side (#9) | 2-3 días |
| 🟢 Baja | NoteCard no usado (#11) | 0.5 días |
| 🟢 Baja | Historial limitado (#6) | 0.5 días |
