# Rediseño Visual de Tarjetas — HomePage (Evolución v2)

**Fecha:** 17 de julio de 2026
**Archivo afectado:** `lib/screens/home_page.dart`
**Inspiración:** Google Keep (minimalismo) + WhatsApp (densidad de información)
**Objetivo:** Lograr una identidad visual propia que combine limpieza, rapidez de lectura y elegancia profesional.

---

## Tabla de Contenidos

1. [Filosofía de Diseño](#1-filosofía-de-diseño)
2. [Resumen de Cambios](#2-resumen-de-cambios)
3. [Detalle por Elemento](#3-detalle-por-elemento)
   - [3.1 Icono de Favorito](#31-icono-de-favorito)
   - [3.2 Formato de Fecha Inteligente](#32-formato-de-fecha-inteligente)
   - [3.3 Layout y Jerarquía Visual](#33-layout-y-jerarquía-visual)
   - [3.4 Tipografía](#34-tipografía)
   - [3.5 Sombras y Bordes](#35-sombras-y-bordes)
   - [3.6 Espaciados](#36-espaciados)
   - [3.7 Gradiente](#37-gradiente)
   - [3.8 Preview](#38-preview)
   - [3.9 Microanimación Nota Nueva](#39-microanimación-nota-nueva)
4. [Estructura Final de la Tarjeta](#4-estructura-final-de-la-tarjeta)
5. [Validación](#5-validación)
6. [Evolución v1 → v2](#6-evolución-v1--v2)

---

## 1. Filosofía de Diseño

Las tarjetas deben transmitir estas sensaciones:
- **Rápidas** — el ojo barre sin esfuerzo
- **Limpias** — sin elementos decorativos innecesarios
- **Modernas** — Material Design 3 con identidad propia
- **Elegantes** — tipografía cuidada, espaciado equilibrado
- **Ligeras** — sin sombras pesadas, sin ruido visual
- **Profesionales** — parece una app de productividad real

Jerarquía de lectura del usuario:
1. **Título** — domina visualmente
2. **Preview** — confirma el contenido
3. **Fecha** — contextualiza (secundaria)
4. **Pin** — indicador sutil (último en leerse)

Nada debe competir con el título. Cada elemento tiene su peso exacto.

---

## 2. Resumen de Cambios

| Elemento | v1 (anterior) | v2 (nuevo) |
|----------|--------------|------------|
| Icono favorito | `Icons.auto_awesome` (18px, visible siempre) | `Icons.push_pin` (13px, 50% opacidad, solo si fijada) |
| Fecha | `dd/MM/yyyy HH:mm` + icono clock | Formato inteligente: "Hoy", "14:35", "Ayer", "Mié", "12 jul" |
| Layout fecha | Fila separada debajo del preview | Misma fila que el título (alineada a la derecha) |
| Posición pin | Derecha del título (competía visualmente) | Bottom-right, linea propia (solo si pinned) |
| Elevación | 1 (sombra) | 0 + borde sutil 0.5px |
| Tamaño título | 15px w600 | 14px w600 |
| Tamaño preview | 13px | 12.5px |
| Preview condicional | Siempre visible | Solo si hay contenido |
| Padding horizontal | 14px | 12px |
| Gradiente alpha | 0.12 → 0.06 | 0.10 → 0.05 (más sutil) |
| Gradiente stops | [0.0, 0.05, 0.15] | [0.0, 0.04, 0.12] (más compacto) |
| Pin condicional | Siempre visible (gris si no pinned) | Solo visible si pinned |
| Animación nota nueva | ❌ No existía | ✅ Fade sutil (400ms, opacidad 85%) |

---

## 3. Detalle por Elemento

### 3.1 Icono de Favorito

**Antes:**
```dart
Icon(Icons.auto_awesome, size: 18,
  color: note.isPinned ? _appColor : Colors.grey.shade300)
```

**Después:**
```dart
Icon(Icons.push_pin, size: 13,
  color: _appColor.withValues(alpha: 0.5))
// Solo renderizado si note.isPinned == true
```

**Justificación:**
- `push_pin` es el icono estándar de Material Design para contenido fijado
- Se reduce de 18px → 13px (38% más pequeño)
- Se oculta completamente cuando la nota NO está fijada (no hay icono gris）
- Aparece solo al fondo-derecha, en su propia línea — no compite con el título
- El usuario puede despinchar tocando el icono; para pinchar usa long-press → menú contextual

### 3.2 Formato de Fecha Inteligente

**Antes:**
```dart
DateFormat('dd/MM/yyyy HH:mm').format(date)  // "17/07/2026 14:35"
```

**Después:** `_formatSmartDate()`

| Antigüedad | Formato | Ejemplo |
|-----------|---------|---------|
| < 1 minuto | `Ahora` | "Ahora" |
| < 1 hora | `Xm` | "35m" |
| Hoy | `HH:mm` | "14:35" |
| Ayer | `Ayer` | "Ayer" |
| 2-6 días | Día abreviado | "Mié", "Jue", "Vie" |
| Este año | `d MMM` | "12 jul" |
| Anterior | `d MMM yyyy` | "12 jul 2025" |

**Justificación:**
- Reduce drásticamente el ancho que ocupa la fecha
- Es mucho más escaneable visualmente
- Sigue el patrón de WhatsApp, Telegram y Google Keep
- Sin icono de reloj — ahorra espacio y ruido visual

### 3.3 Layout y Jerarquía Visual

**Layout final (2-3 líneas):**

```
No fijada (2 líneas):
┌─────────────────────────────────────┐
│  NOTA 025                      Hoy  │  ← Título (14px w600) + Fecha (11px)
│  Comprar leche y pan en el su...    │  ← Preview (12.5px, 1 línea, ellipsis)
└─────────────────────────────────────┘

Fijada (3 líneas):
┌─────────────────────────────────────┐
│  NOTA 025                      Hoy  │
│  Comprar leche y pan en el su...    │
│                              📌     │  ← Pin (13px, 50% alpha, alineado derecha)
└─────────────────────────────────────┘

Sin contenido (1-2 líneas):
┌─────────────────────────────────────┐
│  NOTA 025                      Hoy  │
└─────────────────────────────────────┘
```

**Jerarquía visual:**
1. **Título** — bold, 14px, ocupa todo el ancho disponible
2. **Preview** — gris suave (#9E9E9E), 12.5px, solo si hay contenido
3. **Fecha** — gris aún más claro (#BDBDBD), 11px, alineada a la derecha del título
4. **Pin** — minúsculo (13px), semi-transparente (50%), al fondo-derecha

### 3.4 Tipografía

| Elemento | Antes | Después | Cambio |
|----------|-------|---------|--------|
| Título | 15px w600 | **14px w600** | -1px |
| Preview | 13px grey700 | **12.5px grey600** | -0.5px, más claro |
| Fecha | 11px grey400 + icono clock | **11px grey400** | Sin icono |

**Justificación:**
- 14px es el estándar de Google Keep para títulos en lista
- 12.5px para preview da el balance justo entre legible y secundario
- La reducción de 15→14px permite más notas visibles sin scroll
- El color grey600 para preview en lugar de grey700 lo hace menos competitivo

### 3.5 Sombras y Bordes

**Antes:**
```dart
Card(elevation: 1, ...)
```

**Después:**
```dart
Card(
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: BorderSide(
      color: colorScheme.primary.withValues(alpha: 0.08),
      width: 0.5,
    ),
  ),
)
```

**Justificación:**
- Elevación 0 elimina la sombra flotante — las tarjetas se sienten más integradas en la superficie
- Borde sutil de 0.5px con 8% de opacidad del color primario: da un límite elegante sin sombra
- Este enfoque es más moderno (usado por Google Keep web, Notion, Linear)
- La sombra previa de elevation 1 apenas se notaba pero añadía ruido visual

### 3.6 Espaciados

| Ubicación | Antes | Después |
|-----------|-------|---------|
| Padding horizontal | 14px | **12px** |
| Padding vertical | 10px | **10px** (sin cambio) |
| Gap título → preview | 2px | **3px** |
| Gap preview → pin | 4px | **4px** (sin cambio) |
| Margen inferior tarjeta | 8px | **8px** (sin cambio) |
| Gap título → fecha | — | **8px** (nuevo) |

**Justificación:**
- Reducir padding horizontal de 14→12px gana 4px de ancho para el título por tarjeta
- El gap título→preview de 3px es el mínimo para separar visualmente sin desperdiciar espacio
- Los 8px de separación título↔fecha en la misma fila son suficientes para respirar

### 3.7 Gradiente

**Antes:**
```dart
colors: [
  colorScheme.primary.withValues(alpha: 0.12),
  colorScheme.primary.withValues(alpha: 0.06),
  Colors.transparent,
],
stops: const [0.0, 0.05, 0.15],
```

**Después:**
```dart
colors: [
  colorScheme.primary.withValues(alpha: 0.10),
  colorScheme.primary.withValues(alpha: 0.05),
  Colors.transparent,
],
stops: const [0.0, 0.04, 0.12],
```

**Justificación:**
- Alpha reducido ligeramente (0.12→0.10, 0.06→0.05) para ser aún más sutil
- Stops más compactos (0.15→0.12) para que el gradiente ocupe menos ancho
- El gradiente sigue siendo el elemento de identidad visual, pero no debe distraer

### 3.8 Preview

- **Siempre 1 línea** con `TextOverflow.ellipsis`
- **Condicional**: solo se renderiza si `note.content.isNotEmpty`
- Si no hay contenido, la tarjeta tiene solo 1-2 líneas (título + pin opcional)

**Justificación:**
- 1 línea es suficiente para identificar el contenido de una nota
- Si el contenido está vacío, no mostrar una línea vacía ahorra espacio vertical
- El ellipsis asegura que tarjetas con texto largo no se expandan

### 3.9 Microanimación Nota Nueva

**Implementación:**
```dart
int? _highlightedNoteId;

// En el FAB handler (al volver del editor):
final maxIdBefore = _notes.isEmpty ? 0 : _notes.map((n) => n.id ?? 0).reduce(max);
// ... después de cargar notas:
final maxIdNow = _notes.map((n) => n.id ?? 0).reduce(max);
if (maxIdNow > maxIdBefore) {
  _highlightedNoteId = maxIdNow;
  Future.delayed(const Duration(milliseconds: 800), () {
    if (mounted) setState(() => _highlightedNoteId = null);
  });
}

// En el widget de la tarjeta:
AnimatedOpacity(
  duration: const Duration(milliseconds: 400),
  opacity: (note.id != null && _highlightedNoteId == note.id) ? 0.85 : 1.0,
  child: ...
)
```

**Efecto:** La nota recién creada hace un fade sutil (opacidad 85% → 100%) en 400ms.

**Justificación:**
- Ayuda al usuario a identificar visualmente cuál es la nota que acaba de crear
- Duración de 400ms (< 500ms solicitados) — apenas perceptible
- El fade es tan sutil que no distrae pero la nota se siente "diferente" momentáneamente
- Se limpia solo después de 800ms

---

## 4. Estructura Final de la Tarjeta

```dart
child: Card(
  margin: const EdgeInsets.only(bottom: 8),
  elevation: 0,
  clipBehavior: Clip.antiAlias,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: BorderSide(
      color: colorScheme.primary.withValues(alpha: 0.08),
      width: 0.5,
    ),
  ),
  child: AnimatedContainer(
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOut,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          colorScheme.primary.withValues(alpha: 0.10),
          colorScheme.primary.withValues(alpha: 0.05),
          Colors.transparent,
        ],
        stops: const [0.0, 0.04, 0.12],
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _navigateToNote(note),
      onLongPress: () => _showNoteOptions(context, note),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 400),
        opacity: (note.id != null && _highlightedNoteId == note.id)
            ? 0.85 : 1.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Row 1: Título + Fecha ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(note.title,
                      style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, height: 1.3,
                      ),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_formatSmartDate(note.createdAt),
                    style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade400,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              // ── Row 2: Preview (solo si hay contenido) ──
              if (note.content.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(note.content,
                  style: TextStyle(
                    fontSize: 12.5, color: Colors.grey.shade600, height: 1.3,
                  ),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ],
              // ── Row 3: Pin (solo si fijada) ──
              if (note.isPinned) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () => _togglePinNote(note),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(Icons.push_pin, size: 13,
                        key: ValueKey(
                          'pin_${note.isPinned}_${AppTheme.currentColorIndex}',
                        ),
                        color: _appColor.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  ),
),
```

---

## 5. Validación

| Herramienta | Resultado |
|-------------|-----------|
| `flutter analyze` | ✅ 0 errores (3 warnings pre-existentes no relacionados) |
| Code review | ✅ Aprobado. Sin issues críticos. |
| Dart syntax | ✅ Válido. Dart 3.9+ collection-if con spread syntax |
| Animaciones | ✅ AnimatedSwitcher, ScaleTransition, AnimatedOpacity preservados |
| Swipe-to-delete | ✅ Funcional (Dismissible inalterado) |
| Long-press menu | ✅ Funcional |
| Pull-to-refresh | ✅ Funcional |

---

## 6. Evolución v1 → v2

### v1 (Rediseño anterior — junio/julio 2026)

- Redujo altura de tarjeta de ~156px → ~82px (47% de ahorro)
- Reemplazó línea vertical de color por gradiente horizontal
- Preview de 2 líneas → 1 línea
- Eliminó "Leer más →"
- Elevación de 4 → 1

### v2 (Rediseño actual — 17 julio 2026)

- Icono `auto_awesome` → `push_pin` (más discreto, estándar Material)
- Fecha estática `dd/MM/yyyy` → formato inteligente contextual
- Fecha se mueve a la fila del título (libera una línea completa)
- Pin se oculta si no está fijado (desaparece el icono gris)
- Elevación 1 → 0 con borde sutil (más moderno, sin sombra)
- Tipografía refinada (14px título, 12.5px preview)
- Preview condicional (solo si hay contenido)
- Padding horizontal 14→12px
- Gradiente más sutil (alpha reducido, stops más compactos)
- **Nueva**: Animación de highlight para nota recién creada

### Comparativa visual

```
v1 (anterior):
┌──────────────────────────────────────┐
│  NOTA 025 (15px bold)        📌     │
│  Comprar leche y pan en el su...    │
│  🕐 17/07/2026 14:35                │
└──────────────────────────────────────┘

v2 (nuevo):
┌──────────────────────────────────────┐
│  NOTA 025 (14px bold)        14:35  │
│  Comprar leche y pan en el su...    │
│                              📌     │
└──────────────────────────────────────┘
```

---

*Documento actualizado: 17 de julio de 2026.*
*Próxima evolución posible: Modo oscuro, indicador de sincronización, paginación.*
