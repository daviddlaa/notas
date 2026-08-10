# Live Notes Engine — Fase 2

**Estado:** ✅ Completado (Julio 2026)  
**Módulo:** `lib/live_notes/`  
**Arquitectura:** Motor desacoplado + Detectores + Widgets

---

## Filosofía

La nota **siempre sigue siendo texto**. El motor **nunca** modifica lo que escribió el usuario:

- ❌ No inserta markdown
- ❌ No convierte automáticamente el contenido
- ❌ No modifica el texto original
- ✅ El motor solamente **analiza**
- ✅ La UI solamente **muestra sugerencias**

---

## Estructura del Módulo

```
lib/live_notes/
├── engine/
│   ├── live_notes_engine.dart          # Motor principal (puro Dart)
│   ├── detector_registry.dart          # Registro central de detectores
│   └── engine_stats.dart               # Estadísticas del motor
├── detectors/
│   ├── live_note_detector.dart         # Interfaz abstracta base
│   ├── shopping_detector.dart          # Detector de compras
│   ├── checklist_detector.dart         # Detector de checklists (explícito + implícito)
│   ├── numbered_list_detector.dart     # Detector de listas numeradas
│   ├── shopping_detector.dart          # Detector de URLs
│   └── ... (más detectores)
├── models/
│   ├── live_note_result.dart           # Modelo base de resultados + enum LiveNoteType
│   ├── detected_item.dart              # Modelo de ítems detectados
│   ├── detector_result.dart            # Clase base para datos de detectores
│   ├── checklist_result.dart           # ChecklistResult + ChecklistItem
│   ├── numbered_list_result.dart       # NumberedListResult + NumberedListItem
│   ├── shopping_result.dart            # ShoppingResult
│   ├── live_note_result.dart           # LiveNoteResult del engine
│   └── ... (más modelos)
└── widgets/
    ├── shopping_summary_card.dart      # Tarjeta de compras
    ├── checklist_summary_card.dart     # Tarjeta de checklist
    ├── numbered_list_summary_card.dart # Tarjeta de listas numeradas
    ├── interactive_checklist.dart      # Widget compartido con checkboxes táctiles
    ├── live_widgets_area.dart          # Área que renderiza todas las tarjetas
    ├── ai_summary_card.dart
    ├── calculator_summary_card.dart
    ├── contact_summary_card.dart
    ├── email_summary_card.dart
    ├── url_summary_card.dart
    ├── phone_summary_card.dart
    ├── ocr_summary_card.dart
    ├── pdf_summary_card.dart
    ├── reminder_summary_card.dart
    └── shopping_summary_card.dart
```

El módulo es **independiente** — no depende de Storage, Screens ni Services (excepto widgets que son UI pura).

---

## Componentes

### 1. `LiveNoteDetector` — Interfaz base

Archivo: `lib/live_notes/detectors/live_note_detector.dart`

```dart
abstract class LiveNoteDetector {
  bool shouldRun(String text);
  LiveNoteResult? detect(String text);
}
```

- `shouldRun()` — Filtro rápido para evitar análisis costoso
- `detect()` — Análisis completo del texto

### 2. `LiveNotesEngine` — Motor principal

Archivo: `lib/live_notes/engine/live_notes_engine.dart`

- **Puramente Dart** — sin dependencia de Flutter
- Recibe el texto de la nota
- Ejecuta **todos** los detectores registrados vía `DetectorRegistry`
- Ordena resultados por prioridad (menor número = mayor prioridad)
- Devuelve `List<LiveNoteResult>`

```dart
final engine = LiveNotesEngine();
final results = engine.analyze(text);
```

### 3. `DetectorRegistry` — Registro central

Archivo: `lib/live_notes/engine/detector_registry.dart`

Mantiene la lista de detectores activos y su prioridad:

```dart
static const List<DetectorEntry> defaultDetectors = [
  DetectorEntry(detector: ShoppingDetector(), priority: 10),
  DetectorEntry(detector: UrlDetector(), priority: 15),
  DetectorEntry(detector: NumberedListDetector(), priority: 18),
  DetectorEntry(detector: ChecklistDetector(), priority: 20),
  DetectorEntry(detector: PhoneDetector(), priority: 30),
  DetectorEntry(detector: EmailDetector(), priority: 35),
  DetectorEntry(detector: CalculatorDetector(), priority: 40),
  DetectorEntry(detector: ReminderDetector(), priority: 45),
  // ... más detectores
];
```

### 4. `LiveNoteResult` — Modelo base

Archivo: `lib/live_notes/models/live_note_result.dart`

```dart
enum LiveNoteType {
  shopping,
  checklist,
  numberedList,
  url,
  phone,
  email,
  calculator,
  reminder,
  contact,
  ocr,
  pdf,
  aiSummary,
}
```

| Campo       | Tipo          | Descripción                                      |
|-------------|---------------|--------------------------------------------------|
| `type`      | `LiveNoteType` | Tipo de resultado (`LiveNoteType.checklist`)      |
| `title`     | `String`      | Título descriptivo (`"Lista de tareas"`)          |
| `subtitle`  | `String`      | Resumen (`"⬜ 2 de 4"`)                            |
| `data`      | `DetectorResult?` | Datos específicos del detector                  |
| `priority`  | `int`         | Prioridad de visualización (menor = primero)     |
| `icon`      | `int`         | Código de icono Material Design                  |

Tiene `==` y `hashCode` implementados para comparación por contenido.

---

## Detectores Implementados

### ShoppingDetector (Fase 1)

Archivo: `lib/live_notes/detectors/shopping_detector.dart`

Detecta líneas con formato `Producto Precio`. Incluye filtro de direcciones para evitar falsos positivos con direcciones como "Mz 17 Villa 4".

**Prioridad:** 10

### ChecklistDetector (Fase 2) ★

Archivo: `lib/live_notes/detectors/checklist_detector.dart`

Detecta listas de tareas en **dos modos**:

#### 1. Explícito (marcadores)
```
[ ] Hacer compras
[x] Estudiar
☐ Leche
☑ Pan
- Pendiente
• Pendiente
```
**Prioridad:** 20

#### 2. Implícito (lenguaje natural)
```
hacer ejercicio
comprar la ropa para el baile
llevar a mi perro al veterinario
```
**Prioridad:** 25

**Heurísticas de detección implícita:**
- Longitud: 3-100 caracteres
- No termina en `.` `!` `?` `;` `:`
- Empieza con verbo en infinitivo (-ar, -er, -ir) o frase corta (2-8 palabras)
- No empieza con palabras de conexión (`y`, `pero`, `porque`, `además`, etc.)
- Mínimo **3 líneas candidatas** para activarse

**FIX: Combinación explícito + implícito (Bug corregido):**
Originalmente, si se detectaba al menos un item explícito, el detector devolvía SOLO ese item ignorando el resto de líneas implícitas. Esto causaba que al marcar un checkbox en el Reader, los demás items desaparecieran.

La solución: detectar explícitos e implícitos por separado, rastrear qué líneas son explícitas (`explicitLineIndices`), y **combinar ambos** en el resultado final.

### NumberedListDetector (Fase 2)

Archivo: `lib/live_notes/detectors/numbered_list_detector.dart`

Detecta listas numeradas en múltiples formatos:

| Formato | Ejemplo |
|---------|---------|
| Números | `1. Comprar`, `10. Pagar` |
| Letras | `a) Opción`, `b) Opción` |
| Romanos | `I. Intro`, `II. Desarrollo` |

**Prioridad:** 18
**Mínimo:** 3 items consecutivos para activarse.

### Otros detectores (Fase 2)

| Detector | Prioridad | Función |
|----------|-----------|---------|
| `UrlDetector` | 15 | Detecta URLs en el texto |
| `PhoneDetector` | 30 | Detecta números de teléfono |
| `EmailDetector` | 35 | Detecta direcciones de email |
| `CalculatorDetector` | 40 | Detecta expresiones matemáticas |
| `ReminderDetector` | 45 | Detecta fechas y recordatorios |

---

## Widgets de UI

### LiveWidgetsArea

Archivo: `lib/live_notes/widgets/live_widgets_area.dart`

Renderiza todas las tarjetas detectadas en un `Column` animado. Usa el `LiveNoteType` para seleccionar el widget adecuado mediante un `switch`.

### ChecklistSummaryCard

Archivo: `lib/live_notes/widgets/checklist_summary_card.dart`

Muestra progreso de tareas: `"⬜ 2 de 4"` o `"✅ Todo completado"`.

### InteractiveChecklist

Archivo: `lib/live_notes/widgets/interactive_checklist.dart`

Widget compartido que renderiza checkboxes táctiles con el texto del item. Usado tanto en el Reader como base para integraciones.

```dart
InteractiveChecklist(
  items: checklist.items,
  colorScheme: colorScheme,
  onToggle: (index) => _toggleItem(index),
  showDividers: true,
)
```

**parseChecklistLine()** — Función top-level que parsa líneas en ambos formatos:
- `[x] nombre`, `[ ] nombre`, `- [x] nombre`, `• [x] nombre`
- `☑ nombre`, `☐ nombre`
- `- nombre`, `• nombre`
- Texto plano (retorna null, usado para detección implícita)

---

## Checkboxes Interactivos en el Reader

### Arquitectura

El Reader (`note_reader_page.dart`) tiene un sistema de checkboxes inline:

1. `_scanChecklistLines()` — Escanea el contenido y mapea items detectados a líneas
2. `_buildContentWithCheckboxes()` — Renderiza línea por línea con checkboxes
3. `_toggleChecklistReader()` — Togglea un item y guarda en SQLite

**Flujo de escaneo:**
```
_liveNoteResults (del engine)
    │
    ▼
Buscar ChecklistResult → extraer item names y estados
    │
    ▼
Para cada línea del texto:
  ├── ¿parseChecklistLine() reconoce formato explícito? → agregar ✓
  └── ¿itemNames.contains(trimmed)? → agregar como implícito ✓
    │
    ▼
_checklistLines = línea por línea con su estado
```

**Flujo de toggle:**
```
Tocar checkbox #3
    │
    ▼
_toggleChecklistReader(2)
    │
    ├── info.item.isChecked == true  → desmarcar (quitar [x])
    └── info.item.isChecked == false → marcar (agregar [x])
    │
    ▼
StorageService.updateNote() → setState → re-escanear → re-analizar
```

### Comportamiento Editor vs Reader

| Pantalla | Comportamiento |
|----------|---------------|
| **Editor** | La tarjeta de checklist solo muestra info (progreso). Al tocarla inserta texto como `" ✅ 50% (2/4)"` en el cursor |
| **Reader** | Checkboxes inline funcionales. Tocar = marcar/desmarcar + guardar automáticamente en SQLite |

**El Editor NO tiene checkboxes inline** para evitar redundancia con el texto editable. Los cambios se ven directamente en el contenido al escribir `[x]` manualmente.

---

## Integración en el Reader

Archivo: `lib/screens/note_reader_page.dart`

```dart
// Decoración visual de items completados
TextStyle(
  decoration: isChecked ? TextDecoration.lineThrough : TextDecoration.none,
  color: isChecked
      ? colorScheme.onSurface.withValues(alpha: 0.45)
      : colorScheme.onSurface,
)
```

El checkbox usa `colorScheme.primary` para el color activo, manteniendo la armonía visual de la app.

---

## Bugs Corregidos Durante Desarrollo

### 🔧 Bug #1 — Comparación por referencia (Fase 1)
`results != _liveNoteResults` siempre era `true` porque son listas nuevas.
→ Reemplazado por `_listsEqual()` que compara elemento por elemento.

### 🔧 Bug #2 — Moneda en nombre del producto (Fase 1)
Para `"Leche USD 2"`, el bucle encontraba el precio sin verificar moneda previa.
→ Verificación post-break del token anterior.

### 🔧 Bug #3 — Animación de salida (Fase 1)
La tarjeta desaparecía instantáneamente al borrar texto.
→ `AnimatedSwitcher` con `FadeTransition`.

### 🔧 Bug #4 — Falsos positivos con direcciones (Fase 1)
Direcciones como `"Mz 17 Villa 4"` se detectaban como compras.
→ Filtro `_addressKeywords` en ShoppingDetector.

### 🔧 Bug #5 — Lectura no detectaba items implícitos (Fase 2) ✅
**Síntoma:** En el Reader, las listas implícitas (sin marcadores) no mostraban checkboxes.

**Causa raíz:** `_scanChecklistLines()` usaba `parseChecklistLine()` que solo reconoce formatos explícitos. Las líneas como `"hacer ejercicio"` no eran parseadas y `_checklistLines` quedaba vacío.

**Solución:** Usar los resultados del engine (`_liveNoteResults`) para mapear nombres de items detectados a líneas del texto. Si el engine detectó un checklist, se usan sus nombres para matchear líneas (tanto explícitas como implícitas).

### 🔧 Bug #6 — Items desaparecían al marcar uno (Fase 2) ✅
**Síntoma:** Al marcar un checkbox en el Reader, los demás items desaparecían.

**Causa raíz:** En `ChecklistDetector.detect()`, cuando se encontraba al menos un item explícito (`[x] hacer ejercicio`), se devolvían **solo esos items**, ignorando completamente las otras líneas implícitas.

**Solución:** Combinar detección explícita e implícita:

```
Antes:
  1. Detecta explícitos → si hay → devuelve SOLOS y TERMINA ❌

Ahora:
  1. Detecta explícitos, guarda qué líneas son (explicitLineIndices)
  2. En líneas restantes, busca implícitos
  3. COMBINA ambos → devuelve lista completa ✅
```

### 🔧 Bug #7 — Toggle fallaba para items implícitos (Fase 2) ✅
**Síntoma:** `_toggleChecklistReader()` tenía `if (parsed.$1 == null) return;` que fallaba silenciosamente para items implícitos porque `parseChecklistLine()` retorna null para texto plano.

**Solución:** Usar `info.item.isChecked` como fuente de verdad para determinar la acción, no `parseChecklistLine()`. Para marcar implícito: añadir `[x] ` al texto plano. Para desmarcar: volver a texto plano.

### 🔧 Bug #8 — contentHash desactualizado (Fase 2)
**Síntoma:** Después de editar, el contentHash SHA-256 no se recalculaba.

**Solución:** Agregar `contentHash: QrUtils.computeHash(content)` en cada `copyWith` del auto-save.

### 🔧 Bug #9 — Retorno null al Reader tras auto-save (Fase 2)
**Síntoma:** El auto-save guardaba en SQLite pero el Reader mostraba datos viejos al volver.

**Solución:** El botón Back y PopScope ahora **siempre** retornan `_buildCurrentNote()` al Reader en vez de `null`.

---

## Archivos Modificados

| Archivo | Cambios |
|---------|---------|
| `lib/live_notes/detectors/checklist_detector.dart` | Detección implícita, combinación explícito+implícito |
| `lib/live_notes/detectors/numbered_list_detector.dart` | Nuevo detector |
| `lib/live_notes/models/numbered_list_result.dart` | Nuevo modelo |
| `lib/live_notes/widgets/interactive_checklist.dart` | Nuevo widget compartido con checkboxes |
| `lib/live_notes/widgets/numbered_list_summary_card.dart` | Nueva tarjeta |
| `lib/live_notes/widgets/live_widgets_area.dart` | Switch cases para nuevos tipos |
| `lib/live_notes/engine/detector_registry.dart` | Registro de nuevos detectores |
| `lib/live_notes/models/live_note_result.dart` | Enum con nuevos LiveNoteTypes |
| `lib/screens/note_reader_page.dart` | `_scanChecklistLines()` con engine results, `_toggleChecklistReader()` con soporte implícito, `_buildContentWithCheckboxes()` |
| `lib/screens/note_editor_page.dart` | Auto-save fix, contentHash, retorno siempre al Reader, limpieza de checkboxes redundantes |

---

## Rendimiento

| Operación              | Complejidad |
|------------------------|-------------|
| Análisis por línea     | O(1)        |
| Análisis total         | O(n)        |
| Parsing de checklist   | O(n)        |
| Expresiones regulares  | Mínimas     |

---

*Documentación actualizada el 28 de julio de 2026.*
