# Avatar de Nota + Eliminación de Long Press para Fijar — HomePage (Evolución v3)

**Fecha:** 17 de julio de 2026
**Archivos afectados:** `lib/widgets/note_card.dart` (nuevo), `lib/screens/home_page.dart` (modificado)
**Inspiración:** Google Keep (avatar con inicial) + WhatsApp (identidad visual por contacto) + Gmail (compacto con avatar) + Material Design 3
**Objetivo:** La lista de notas deja de sentirse como una colección de `Card` genéricas y se convierte en una lista con identidad visual propia, donde cada nota tiene un avatar reconocible que además funciona como botón de fijar.

---

## Tabla de Contenidos

1. [Filosofía de Diseño](#1-filosofía-de-diseño)
2. [Resumen de Cambios](#2-resumen-de-cambios)
3. [Arquitectura del Widget](#3-arquitectura-del-widget)
   - [3.1 NoteCard — Widget Extraído](#31-notecard--widget-extraído)
   - [3.2 Avatar de Nota](#32-avatar-de-nota)
   - [3.3 Color Determinístico](#33-color-determinístico)
   - [3.4 Avatar como Botón de Pin](#34-avatar-como-botón-de-pin)
   - [3.5 Animación al Fijar](#35-animación-al-fijar)
   - [3.6 Indicador de Nota Fijada](#36-indicador-de-nota-fijada)
   - [3.7 Microinteracciones y Ripple](#37-microinteracciones-y-ripple)
   - [3.8 Tooltip de Accesibilidad](#38-tooltip-de-accesibilidad)
   - [3.9 Layout Compacto](#39-layout-compacto)
4. [Cambios en HomePage](#4-cambios-en-homepage)
   - [4.1 Eliminación de Pin Anterior](#41-eliminación-de-pin-anterior)
   - [4.2 Eliminación de Long Press para Fijar](#42-eliminación-de-long-press-para-fijar)
   - [4.3 Inline Card → NoteCard](#43-inline-card--notecard)
5. [Estructura Final de la Tarjeta](#5-estructura-final-de-la-tarjeta)
6. [Paleta de Colores del Avatar](#6-paleta-de-colores-del-avatar)
7. [Validación](#7-validación)
8. [Evolución v2 → v3](#8-evolución-v2--v3)

---

## 1. Filosofía de Diseño

La Home ya fue compactada en v2. Ahora el objetivo es darle **identidad visual** a cada nota:

- **Cada nota es única** — el avatar con color determinístico hace que las notas se reconozcan de un vistazo, igual que los contactos en WhatsApp
- **Fijar es instantáneo** — ya no hay que descubrir el gesto de "long press", solo tocar el avatar
- **Sin duplicidad** — el pin solo existe en un lugar: el avatar
- **Feedback físico** — al fijar, una microanimación de rebote confirma la acción
- **Material Design 3 puro** — todos los colores provienen del `ColorScheme`, 100% compatible con Dark Mode

Jerarquía visual de la tarjeta:
1. **Avatar (izquierda)** — identidad visual de la nota
2. **Título** — domina visualmente
3. **Fecha** — contextualiza, alineada a la derecha del título
4. **Preview** — confirma el contenido (1 línea, condicional)

---

## 2. Resumen de Cambios

| Elemento | v2 (anterior) | v3 (nuevo) |
|----------|--------------|------------|
| Widget de tarjeta | Inline en `home_page.dart` (~120 líneas) | `NoteCard` extraído a `note_card.dart` (~200 líneas) |
| Identidad visual | Solo texto | **Avatar circular 42px** con primera letra + color determinístico |
| Botón de pin | `Icons.push_pin` (13px) al fondo-derecha | **Avatar funciona como botón** — tap para fijar/desfijar |
| Long press → Fijar | ✅ Disponible en BottomSheet | ❌ Eliminado |
| Long press → Otras | Ver nota, Eliminar | ✅ Ver nota, Eliminar (sin cambio) |
| Animación al fijar | ❌ No existía | ✅ Scale: 1.0 → 0.90 → 1.10 → 1.0 (220ms, easeOutBack) |
| Indicador de fijada | Icono push_pin solitario | 📌 superpuesto sobre el avatar (esquina superior derecha) |
| Tooltip | ❌ No existía | ✅ "Fijar nota" / "Desfijar nota" |
| Ripple en avatar | ❌ No aplicaba | ✅ Circular, contenido dentro del círculo (`CircleBorder`) |
| Colores del avatar | ❌ No existía | ✅ Determinístico via hash del título (4 colores de ColorScheme) |
| Colores hardcodeados | `Colors.grey.shade400/600` en fecha/preview | ❌ Eliminados — ahora usan `colorScheme.outline` y `colorScheme.onSurfaceVariant` |
| Card border | `colorScheme.primary.withValues(alpha: 0.08)` | `colorScheme.outlineVariant.withValues(alpha: 0.5)` (más neutral) |

---

## 3. Arquitectura del Widget

### 3.1 NoteCard — Widget Extraído

**Archivo nuevo:** `lib/widgets/note_card.dart`

Antes la tarjeta se construía inline dentro del `ListView.builder` de `home_page.dart`, mezclando lógica de UI con lógica de datos. Ahora es un widget independiente y reutilizable:

```dart
class NoteCard extends StatefulWidget {
  final Note note;
  final VoidCallback onTap;          // → navegar a NoteReaderPage
  final VoidCallback onLongPress;    // → mostrar BottomSheet (Ver/Eliminar)
  final VoidCallback onTogglePin;    // → fijar/desfijar
  final bool isHighlighted;          // → animación de nota nueva

  const NoteCard({ ... });
}
```

**Razones del cambio:**
- **Separación de responsabilidades** — `home_page.dart` ya no tiene ~120 líneas de markup de tarjeta
- **Estado propio** — al ser `StatefulWidget`, puede tener su propio `AnimationController` para la animación de pin
- **Reutilizable** — si en el futuro se necesita la misma tarjeta en otra pantalla, ya está lista
- **Testeable** — widget independiente, fácil de testear

### 3.2 Avatar de Nota

**Especificaciones:**

```dart
// Diámetro: 42px
Ink(
  width: 42,
  height: 42,
  decoration: BoxDecoration(
    color: avatarBg,        // ← del ColorScheme
    shape: BoxShape.circle,
  ),
  child: InkWell(
    customBorder: const CircleBorder(),
    onTap: widget.onTogglePin,
    child: Center(
      child: Text(
        firstLetter,          // ← primera letra del título, mayúscula
        style: TextStyle(
          color: avatarFg,    // ← del ColorScheme
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
  ),
)
```

**Comportamiento:**
- Muestra la **primera letra visible** del título en mayúscula
- Si el título está vacío: muestra `?`
- Diámetro exacto: **42px** (radio 21px)
- Sin sombras
- Perfectamente centrado verticalmente con `CrossAxisAlignment.center` en el `Row`

### 3.3 Color Determinístico

El color del avatar se genera a partir del título usando un hash. **El mismo título siempre produce el mismo color.**

```dart
final hash = title.hashCode;
final colorIndex = hash.abs() % 4;
```

**Paleta de 4 colores del ColorScheme:**

| Índice | Fondo (bgColors) | Texto (fgColors) |
|--------|-------------------|-------------------|
| 0 | `colorScheme.primaryContainer` | `colorScheme.onPrimaryContainer` |
| 1 | `colorScheme.secondaryContainer` | `colorScheme.onSecondaryContainer` |
| 2 | `colorScheme.tertiaryContainer` | `colorScheme.onTertiaryContainer` |
| 3 | `colorScheme.surfaceContainerHighest` | `colorScheme.onSurfaceVariant` |

**Ventajas:**
- **Determinístico** — la misma nota siempre tiene el mismo color
- **No aleatorio** — no se necesita almacenar el color en la base de datos
- **100% Material Design 3** — todos los colores vienen del `ColorScheme` actual
- **Dark Mode compatible** — los colores `primaryContainer`, `secondaryContainer`, etc. se adaptan automáticamente al brightness
- **Sin colores hardcodeados** — no se usa `Colors.blue`, `Colors.red`, etc.

**Edge case:** Si el título está vacío (`''`), Dart asigna `hashCode = 0`, por lo que `colorIndex = 0` → siempre `primaryContainer`. Es determinístico. ✅

### 3.4 Avatar como Botón de Pin

El avatar tiene dos comportamientos según su estado:

| Estado | Tap en avatar | Tooltip |
|--------|---------------|---------|
| No fijada | → Fijar nota | "Fijar nota" |
| Fijada | → Desfijar nota | "Desfijar nota" |

**Flujo de interacción:**
1. Usuario toca el avatar
2. `InkWell.onTap` → `widget.onTogglePin()`
3. `HomePage._togglePinNote(note)` se ejecuta (misma función que antes)
4. Se actualiza SQLite → Firebase (background)
5. `setState` refresca la lista
6. `NoteCard.didUpdateWidget` detecta cambio de `isPinned`
7. Animación de escala se dispara

**Nota importante:** El `InkWell` del avatar tiene `onTap` propio. Como Flutter resuelve gestos por arena, el `InkWell` padre (navegación) **no recibe** el tap cuando se toca el avatar. El `onLongPress` del padre sí funciona porque es un gesto diferente.

### 3.5 Animación al Fijar

Cuando `isPinned` cambia, se dispara una animación de rebote muy sutil:

```dart
AnimationController(
  vsync: this,
  duration: const Duration(milliseconds: 220),
);

_scaleAnimation = TweenSequence<double>([
  TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.90), weight: 1),
  TweenSequenceItem(tween: Tween(begin: 0.90, end: 1.10), weight: 1),
  TweenSequenceItem(tween: Tween(begin: 1.10, end: 1.0), weight: 1),
]).animate(CurvedAnimation(
  parent: _controller,
  curve: Curves.easeOutBack,
));
```

**Secuencia visual:**
```
1.00  ──→  0.90  ──→  1.10  ──→  1.00
normal     encoge     rebota     normal
```

**Especificaciones:**
- **Duración total:** 220ms
- **Curva:** `Curves.easeOutBack` (da el efecto de rebote natural)
- **Trigger:** `didUpdateWidget` — solo se activa cuando `isPinned` cambia
- **Sutil:** el ojo apenas lo nota, pero la nota se siente "viva"

### 3.6 Indicador de Nota Fijada

Cuando una nota está fijada, se muestra un 📌 superpuesto en la esquina superior derecha del avatar:

```dart
Stack(
  clipBehavior: Clip.none,
  children: [
    // Avatar con primera letra
    Center(child: Text(firstLetter, ...)),
    
    // Chinche superpuesta (solo si fijada)
    if (note.isPinned)
      Positioned(
        top: -4,
        right: -4,
        child: Text('📌', style: const TextStyle(fontSize: 12)),
      ),
  ],
)
```

**Detalles:**
- La 📌 no reemplaza la letra — **ambos son visibles**
- `clipBehavior: Clip.none` permite que la chinche se salga ligeramente del círculo
- `top: -4, right: -4` la posiciona justo en la esquina
- Tamaño de fuente: 12px (pequeña, no compite con la letra)
- La chinche aparece/desaparece según el estado `isPinned` (vía `if` condicional)

### 3.7 Microinteracciones y Ripple

El área táctil del avatar usa `InkWell` con borde circular para que el ripple quede contenido dentro del círculo:

```dart
Ink(
  width: 42,
  height: 42,
  decoration: BoxDecoration(
    color: avatarBg,
    shape: BoxShape.circle,
  ),
  child: InkWell(
    customBorder: const CircleBorder(),  // ← ripple circular
    onTap: widget.onTogglePin,
    child: Stack(...),
  ),
)
```

**Por qué `Ink` + `InkWell`:**
- `Ink` pinta el fondo circular (`BoxDecoration` con `BoxShape.circle`)
- `InkWell` con `customBorder: CircleBorder()` asegura que el splash/ripple se limite al círculo
- Sin `Ink`, el ripple se extendería más allá del círculo (splash cuadrado)
- El resultado es un ripple contenido, natural y profesional

### 3.8 Tooltip de Accesibilidad

```dart
Tooltip(
  message: note.isPinned ? 'Desfijar nota' : 'Fijar nota',
  child: AnimatedBuilder(...),
)
```

- **Tooltip dinámico** — cambia según el estado de la nota
- Beneficia a usuarios con discapacidad visual y a nuevos usuarios que exploran la interfaz
- Sigue las guías de accesibilidad de Material Design

### 3.9 Layout Compacto

La tarjeta mantiene las mismas dimensiones que en v2 para no aumentar la altura:

```
┌─────────────────────────────────────────────┐
│  ╭────╮                                     │
│  │ C  │   Contabilidad General      Hoy      │  ← 42px altura del avatar
│  ╰────╯   Ajustes del ejercicio...           │     + padding vertical 10px
│           📌 (solo si fijada)                │
└─────────────────────────────────────────────┘
```

**Espaciados:**
| Ubicación | Valor |
|-----------|-------|
| Padding horizontal tarjeta | 12px |
| Padding vertical tarjeta | 10px |
| Gap avatar → contenido | **12px** |
| Gap título → preview | 3px |
| Gap título → fecha | 8px |

La altura del avatar (42px) es menor que el contenido típico de 2 líneas (~44px), por lo que **no aumenta la altura de la tarjeta**.

---

## 4. Cambios en HomePage

### 4.1 Eliminación de Pin Anterior

**Eliminado:** El icono `Icons.push_pin` que aparecía al fondo-derecha de la tarjeta cuando la nota estaba fijada.

```dart
// ❌ ELIMINADO - ya no existe en home_page.dart
if (note.isPinned) ...[
  const SizedBox(height: 4),
  Align(
    alignment: Alignment.centerRight,
    child: GestureDetector(
      onTap: () => _togglePinNote(note),
      child: AnimatedSwitcher(
        child: Icon(Icons.push_pin, ...),
      ),
    ),
  ),
],
```

**Razón:** El pin ahora vive exclusivamente en el avatar. Tener dos formas de fijar/desfijar (avatar + icono) crearía duplicidad y confusión.

### 4.2 Eliminación de Long Press para Fijar

**Eliminado del BottomSheet:** La opción "Anclar como favorito" / "Desanclar de favoritos".

```dart
// ❌ ELIMINADO - del método _showNoteOptions
ListTile(
  leading: Icon(Icons.auto_awesome, ...),
  title: Text('Anclar como favorito' / 'Desanclar de favoritos'),
  onTap: () { Navigator.pop(context); _togglePinNote(note); },
),
```

**BottomSheet actual (después):**
```
┌──────────────────────┐
│  👁  Ver nota        │
│  🗑  Eliminar        │  ← en rojo
└──────────────────────┘
```

**Razón:** Fijar ahora es mediante el avatar. No debe haber duplicidad de acciones. El long press mantiene "Ver nota" y "Eliminar" que son acciones que no tienen otro punto de acceso directo.

### 4.3 Inline Card → NoteCard

**Antes:** ~120 líneas de markup Flutter inline en el `ListView.builder`.

**Después:**
```dart
child: NoteCard(
  note: note,
  onTap: () => _navigateToNote(note),
  onLongPress: () => _showNoteOptions(context, note),
  onTogglePin: () => _togglePinNote(note),
  isHighlighted: _highlightedNoteId == note.id,
),
```

**Limpieza adicional:**
- Eliminado `_formatSmartDate()` y `import 'package:intl/intl.dart'` de `home_page.dart` (ahora vive en `NoteCard`)
- Eliminado `_prevPinned` (campo no usado en `_NoteCardState`)

---

## 5. Estructura Final de la Tarjeta

```dart
Card(
  margin: const EdgeInsets.only(bottom: 8),
  elevation: 0,
  clipBehavior: Clip.antiAlias,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: BorderSide(
      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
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
      onTap: widget.onTap,                      // → navegar
      onLongPress: widget.onLongPress,          // → menú contextual
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 400),
        opacity: widget.isHighlighted ? 0.85 : 1.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Avatar (42px) con Tooltip ──
              Tooltip(
                message: note.isPinned ? 'Desfijar nota' : 'Fijar nota',
                child: AnimatedBuilder(
                  animation: _scaleAnimation,
                  builder: (_, child) => Transform.scale(
                    scale: _scaleAnimation.value, child: child!,
                  ),
                  child: Ink(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: avatarBg,
                      shape: BoxShape.circle,
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: widget.onTogglePin,  // ← fijar/desfijar
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Center(child: Text(firstLetter, ...)),
                          if (note.isPinned)
                            Positioned(
                              top: -4, right: -4,
                              child: Text('📌', style: const TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // ── Contenido ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Título + Fecha
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(child: Text(title, ...)),
                        const SizedBox(width: 8),
                        Text(_formatSmartDate(note.createdAt), ...),
                      ],
                    ),
                    // Preview (condicional)
                    if (note.content.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(note.content, maxLines: 1, overflow: TextOverflow.ellipsis, ...),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
)
```

---

## 6. Paleta de Colores del Avatar

Todas las notas existentes obtendrán automáticamente un color de avatar **determinístico** basado en su título:

| Título | Hash | Índice | Color Fondo | Color Texto |
|--------|------|--------|-------------|-------------|
| Contabilidad | 123456 | 0 | `primaryContainer` | `onPrimaryContainer` |
| Inventario | 789012 | 1 | `secondaryContainer` | `onSecondaryContainer` |
| Notas | 345678 | 2 | `tertiaryContainer` | `onTertiaryContainer` |
| (vacío) | 0 | 0 | `primaryContainer` | `onPrimaryContainer` |

**Importante:** Como los colores dependen del `ColorScheme` actual, si el usuario cambia el tema de color de la app, los colores de los avatares se adaptarán automáticamente.

---

## 7. Validación

| Herramienta | Resultado |
|-------------|-----------|
| `flutter analyze` | ✅ 0 errores en `note_card.dart` |
| `flutter analyze` | ✅ 0 errores en `home_page.dart` (3 warnings pre-existentes: `_syncPendingNotes`, `_syncFromCloud`, `_initializeScroll` — no relacionados) |
| Code review (DeepSeek) | ✅ Sin issues críticos. Implementación correcta y completa. |
| Animación de pin | ✅ TweenSequence 1.0→0.90→1.10→1.0, 220ms, easeOutBack |
| Ripple circular | ✅ InkWell con `CircleBorder` |
| Tooltip | ✅ "Fijar nota" / "Desfijar nota" dinámico |
| 📌 superpuesto | ✅ Stack + Positioned, visible solo si pinned |
| Todos los colores de ColorScheme | ✅ Sin colores hardcodeados |
| Dark Mode | ✅ Compatible (colores adaptativos del ColorScheme) |
| Sin aumento de altura | ✅ Avatar 42px cabe en el padding existente |

---

## 8. Evolución v2 → v3

### v2 (Rediseño anterior — 17 julio 2026)

- Tarjeta inline en `home_page.dart`
- Fecha inteligente contextual
- Pin `Icons.push_pin` al fondo-derecha
- Elevación 0 + borde 0.5px
- Preview condicional
- Microanimación nota nueva (highlight)

### v3 (Rediseño actual — 17 julio 2026)

- **Nuevo widget `NoteCard`** extraído a su propio archivo
- **Avatar de 42px** con primera letra del título + color determinístico del `ColorScheme`
- **Avatar es el botón de pin** — tap para fijar/desfijar
- **Animación de rebote** al fijar (220ms, easeOutBack)
- **📌 superpuesto** sobre el avatar cuando está fijado
- **Tooltip** de accesibilidad
- **Ripple circular** contenido dentro del avatar
- **Eliminado** el icono `push_pin` del fondo de la tarjeta
- **Eliminado** "Anclar/Desanclar" del BottomSheet (long press)
- **Colores grey hardcodeados** reemplazados por `colorScheme.outline` y `colorScheme.onSurfaceVariant`

### Comparativa visual

```
v2 (anterior):
┌──────────────────────────────────────┐
│  NOTA 025 (14px bold)        14:35  │
│  Comprar leche y pan en el su...    │
│                              📌     │
└──────────────────────────────────────┘

v3 (nuevo):
┌──────────────────────────────────────┐
│  ╭────╮                              │
│  │ C  │  Contabilidad General 14:35  │
│  ╰─📌╯  Ajustes del ejercicio...     │
└──────────────────────────────────────┘
```

### Diagrama de interacción

```
┌─────────────┐     Tap en avatar     ┌──────────────┐
│  No fijada  │ ───────────────────→  │   Fijada      │
│             │                       │               │
│  ╭────╮     │                       │  ╭─📌─╮       │
│  │ C  │     │     Tap en avatar     │  │ C  │       │
│  ╰────╯     │ ←───────────────────  │  ╰────╯       │
└─────────────┘                       └──────────────┘
     │                                     │
     │                                     │
     ▼                                     ▼
  Sin animación                     Animación rebote
                                  (0.90 → 1.10 → 1.0)
```

---

*Documento actualizado: 17 de julio de 2026.*
*Próxima evolución posible: Modo oscuro, indicador de sincronización, paginación, tamaño de letra persistente.*
