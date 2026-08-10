# Refinamiento Visual Premium — NoteReaderPage (Fase 2)

**Fecha:** 17 de julio de 2026
**Archivo afectado:** `lib/screens/note_reader_page.dart`
**Inspiración:** Google Keep + Apple Notes + Material Design 3
**Objetivo:** Llevar la pantalla de lectura al siguiente nivel — que transmita tranquilidad, limpieza y elegancia; que se sienta como leer una hoja real.

---

## Tabla de Contenidos

1. [Filosofía de Diseño](#1-filosofía-de-diseño)
2. [Resumen de Cambios](#2-resumen-de-cambios)
3. [Detalle por Requerimiento](#3-detalle-por-requerimiento)
   - [1. Header más liviano](#1-header-más-liviano)
   - [2. Back más integrado](#2-back-más-integrado)
   - [3. Animación del Header](#3-animación-del-header)
   - [4. Animación del Contenido](#4-animación-del-contenido)
   - [5. Fecha más Elegante](#5-fecha-más-elegante)
   - [6. Separador con Gradiente](#6-separador-con-gradiente)
   - [7. Contenido Tipo Hoja Real](#7-contenido-tipo-hoja-real)
   - [8. Mejor Tipografía](#8-mejor-tipografía)
   - [9. Scroll más Natural](#9-scroll-más-natural)
   - [10. Scrollbar Moderna](#10-scrollbar-moderna)
   - [11. Footer Flotante Visualmente](#11-footer-flotante-visualmente)
   - [12. Jerarquía en Botones del Footer](#12-jerarquía-en-botones-del-footer)
   - [13. Animaciones de Botones](#13-animaciones-de-botones)
   - [14. Transición al Abrir la Nota](#14-transición-al-abrir-la-nota)
   - [15. Estado Vacío](#15-estado-vacío)
   - [16. Accesibilidad](#16-accesibilidad)
   - [17. Código No Modificado](#17-código-no-modificado)
   - [18. Material Design 3](#18-material-design-3)
   - [19. Continuidad Cromática](#19-continuidad-cromática)
4. [Arquitectura de Animaciones](#4-arquitectura-de-animaciones)
5. [Estructura Final del Layout](#5-estructura-final-del-layout)
6. [Validación](#6-validación)

---

## 1. Filosofía de Diseño

Esta fase de refinamiento parte de la base establecida en el [primer rediseño](rediseno-note-reader-page.md) (eliminación de AppBar y conversión a hoja de notas). Ahora se busca la excelencia en los detalles:

- **Liviano** — cada elemento ocupa solo el espacio que necesita
- **Con propósito** — cada píxel y cada animación tienen una razón
- **Que respire** — el blanco/espacio negativo es un elemento de diseño activo
- **Cohesionado** — la transición desde Home debe sentirse continua, no un salto
- **Maduro** — comparable a Google Keep y Apple Notes, pero con personalidad propia
- **Accesible** — tooltips, ripple, contraste, Material Motion

---

## 2. Resumen de Cambios

| # | Área | Cambio | Archivo |
|---|------|--------|---------|
| 1 | Header | Padding reducido, `BoxConstraints.tightFor(40×40)` en IconButtons | `note_reader_page.dart` |
| 2 | Back-Botón | GestureDetector + 2px separación con título, sin círculos/fondos | `note_reader_page.dart` |
| 3 | Animación entrada | Fade + Slide desde arriba, 250ms, Curves.easeOut | `note_reader_page.dart` |
| 4 | Animación contenido | Fade + Slide vertical ligero, 200ms, secuenciado | `note_reader_page.dart` |
| 5 | Fecha | `_formatSmartDate()` con 🕒 relativo, fontSize 11, letterSpacing 0.2 | `note_reader_page.dart` |
| 6 | Separador | Container con LinearGradient (transparente → sutil → transparente) | `note_reader_page.dart` |
| 7 | Contenido | 12px de separación entre divider y SelectableText | `note_reader_page.dart` |
| 8 | Tipografía | height 1.9, letterSpacing 0.15 en SelectableText | `note_reader_page.dart` |
| 9 | Scroll | BouncingScrollPhysics iOS / ClampingScrollPhysics Android | `note_reader_page.dart` |
| 10 | Scrollbar | Scrollbar con `thumbVisibility: false`, `interactive: true` | `note_reader_page.dart` |
| 11 | Footer | Separador .5px + 8px gap antes del footer | `note_reader_page.dart` |
| 12 | Footer | Parámetro `isPrimary` en `_buildActionButton` (Editar = primario) | `note_reader_page.dart` |
| 13 | Botones | `splashRadius: 20` en IconButtons, ripple MD3 | `note_reader_page.dart` |
| 14 | Transición | `fadeScaleRoute()`: Fade + Scale 97%→100%, 220ms | `note_reader_page.dart`, `home_page.dart`, `note_editor_page.dart` |
| 15 | Vacío | Render condicional con tipografía secundaria itálica | `note_reader_page.dart` |
| 16 | Accesibilidad | Tooltips en Back, Play, Aa, Menú, Footer | `note_reader_page.dart` |
| 17 | Lógica | Storage, Firestore, SQLite, Screenshot, QR, Share, Copy, Edit, TTS, PopScope intactos | — |
| 18 | MD3 | Todos los colores desde ColorScheme, zero hardcodeos | `note_reader_page.dart` |
| 19 | Acento | Línea de acento cromático bajo el header (primary con alpha 0.07) | `note_reader_page.dart` |

---

## 3. Detalle por Requerimiento

### 1. Header más Liviano

**Antes:**
```dart
Padding(
  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
  child: Row(children: [/* IconButtons por defecto */]),
)
```

**Después:**
```dart
Padding(
  padding: const EdgeInsets.fromLTRB(16, 4, 12, 0), // reducido
  child: Row(children: [
    IconButton(
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      splashRadius: 20,
      // ...
    ),
  ]),
)
```

**Cambios:**
- Padding izquierdo: 20 → 16 px
- Padding derecho: 20 → 12 px
- Todos los `IconButton` ahora usan `constraints: BoxConstraints.tightFor(width: 40, height: 40)` y `splashRadius: 20`
- El botón Back ya no es IconButton (ver punto 2)

### 2. Back más Integrado

**Antes:**
```dart
IconButton(
  icon: const Icon(CupertinoIcons.back),
  onPressed: () => Navigator.popUntil(...),
  tooltip: 'Volver',
),
const SizedBox(width: 4),  // 4px de separación
```

**Después:**
```dart
Tooltip(
  message: 'Volver',
  child: GestureDetector(
    onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
    child: Container(
      padding: const EdgeInsets.all(8),
      child: Icon(CupertinoIcons.back, size: 20, color: colorScheme.onSurface),
    ),
  ),
),
const SizedBox(width: 2),  // 2px de separación (estilo Google Keep)
```

**Reglas de estilo:**
- Sin círculo alrededor del icono
- Sin fondo/background
- Sin `Material` widget
- Separación de solo 2px con el título
- El icono es más pequeño (20px vs default 24px)
- Tooltip incluido para accesibilidad

**Resultado visual:**
```
←  Mi Nota                          ▶  Aa  ⋮
^^
|  └── 2px de separación
└────── Icono sin círculo, 20px
```

### 3. Animación del Header

Se agregó un `AnimationController` dedicado con `TickerProviderStateMixin`:

```dart
_headerAnimCtrl = AnimationController(
  duration: const Duration(milliseconds: 250),
  vsync: this,
);
_headerSlide = Tween<Offset>(
  begin: const Offset(0, -0.25),  // 25% de la altura hacia arriba
  end: Offset.zero,
).animate(CurvedAnimation(
  parent: _headerAnimCtrl,
  curve: Curves.easeOut,
));
_headerFade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
  parent: _headerAnimCtrl,
  curve: Curves.easeOut,
));
```

**Aplicación:**
```dart
FadeTransition(
  opacity: _headerFade,
  child: SlideTransition(
    position: _headerSlide,
    child: _buildHeaderRow(colorScheme, isTextTooLong),
  ),
),
```

**Especificaciones:**
- Duración: 250 ms
- Curva: `Curves.easeOut` (suave al final)
- Slide: desde `Offset(0, -0.25)` (viene desde arriba)
- Fade: 0 → 1
- Se inicia inmediatamente en `initState()`

### 4. Animación del Contenido

```dart
_contentAnimCtrl = AnimationController(
  duration: const Duration(milliseconds: 200),
  vsync: this,
);
_contentSlide = Tween<Offset>(
  begin: const Offset(0, 0.05),  // 5% hacia abajo
  end: Offset.zero,
).animate(CurvedAnimation(
  parent: _contentAnimCtrl,
  curve: Curves.easeOut,
));
_contentFade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
  parent: _contentAnimCtrl,
  curve: Curves.easeOut,
));
```

**Secuenciación:**
```dart
_headerAnimCtrl.forward();  // inmediato
Future.delayed(const Duration(milliseconds: 100), () {
  if (mounted) _contentAnimCtrl.forward();  // 100ms después
});
```

**Especificaciones:**
- Duración: 200 ms
- Curva: `Curves.easeOut`
- Slide: desde `Offset(0, 0.05)` — solo 5%, muy sutil
- Fade: 0 → 1
- Inicia 100ms después del header para crear cascada

### 5. Fecha más Elegante

**Antes:**
```dart
String _formatDate(String dateStr) {
  final date = DateTime.parse(dateStr);
  return DateFormat('dd/MM/yyyy HH:mm').format(date);
}
// style: fontSize 12, onSurfaceVariant alpha 0.7
```

**Después:**
```dart
String _formatSmartDate(String dateStr) {
  final date = DateTime.parse(dateStr);
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inMinutes < 1) return '🕒 Ahora';
  if (diff.inMinutes < 60) return '🕒 Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return '🕒 Hace ${diff.inHours}h';
  if (diff.inDays == 1) return '🕒 Ayer';
  if (diff.inDays < 7) return '🕒 Hace ${diff.inDays} días';
  return DateFormat('d MMM · HH:mm').format(date);  // "17 jul · 14:35"
}
// style: fontSize 11, letterSpacing 0.2, fontWeight w400, onSurfaceVariant alpha 0.55
```

**Formateo condicional:**

| Diferencia | Formato | Ejemplo |
|------------|---------|---------|
| < 1 min | `🕒 Ahora` | 🕒 Ahora |
| < 1 hora | `🕒 Hace X min` | 🕒 Hace 5 min |
| < 24 horas | `🕒 Hace Xh` | 🕒 Hace 3h |
| 1 día | `🕒 Ayer` | 🕒 Ayer |
| < 7 días | `🕒 Hace X días` | 🕒 Hace 2 días |
| ≥ 7 días | `d MMM · HH:mm` | 17 jul · 14:35 |

### 6. Separador con Gradiente

**Antes:**
```dart
Divider(height: 20, thickness: 0.5,
  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
)
```

**Después:**
```dart
Container(
  height: 0.5,
  decoration: BoxDecoration(
    gradient: LinearGradient(
      colors: [
        Colors.transparent,
        colorScheme.outlineVariant.withValues(alpha: 0.35),
        Colors.transparent,
      ],
      stops: const [0.0, 0.5, 1.0],
    ),
  ),
)
```

**Visual:**
```
                outlineVariant @ 35%
        ┌─────────────▓─────────────┐
        │           ▓▓▓▓▓           │
┌───────┴───── transparent ──┬──────┘
│                            │
0.0                         1.0
```

### 7. Contenido Tipo Hoja Real

**Antes:** El texto comenzaba a 8px del divider.

**Después:** Se aumentó a 12px de separación:

```dart
// En _buildContent:
Padding(
  padding: const EdgeInsets.only(top: 12),
  child: SelectableText(/* ... */),
)
```

Además, el padding horizontal ahora es de 52px a la izquierda (alineado con el texto del título) y 20px a la derecha:

```dart
// En SingleChildScrollView:
padding: const EdgeInsets.fromLTRB(52, 0, 20, 20),
```

### 8. Mejor Tipografía

**Antes:**
```dart
SelectableText(
  _note.content,
  style: TextStyle(fontSize: _fontSize, height: 1.8, color: ...),
)
```

**Después:**
```dart
SelectableText(
  _note.content,
  style: TextStyle(
    fontSize: _fontSize,
    height: 1.9,           // más espacio entre líneas
    letterSpacing: 0.15,   // tracking sutil
    color: colorScheme.onSurface,
  ),
)
```

### 9. Scroll más Natural

```dart
final scrollPhysics = Platform.isIOS
    ? const BouncingScrollPhysics()  // iOS: rebote elástico
    : const ClampingScrollPhysics(); // Android: tope duro
```

**Uso:**
```dart
SingleChildScrollView(
  physics: scrollPhysics,
  // ...
)
```

**Nota:** Requiere `import 'dart:io';` para acceder a `Platform.isIOS`.

### 10. Scrollbar Moderna

```dart
Scrollbar(
  thumbVisibility: false,    // solo visible al hacer scroll
  interactive: true,         // permite arrastrar
  radius: const Radius.circular(20),
  controller: _scrollController,
  child: SingleChildScrollView(
    controller: _scrollController,  // mismo controller
    // ...
  ),
)
```

Se agregó `ScrollController` al estado para sincronizar el Scrollbar con el contenido.

### 11. Footer Flotante Visualmente

Se reemplazó la sombra del footer por un separador delgado:

```dart
// _buildFooterSeparator
Container(
  height: 0.5,
  color: colorScheme.outlineVariant.withValues(alpha: 0.25),
),
const SizedBox(height: 8),  // 8px de separación
_buildFooter(colorScheme),
```

**Antes:** Footer con `boxShadow` (blurRadius 10, color black 5%).

**Después:** Línea sutil de 0.5px + 8px de espacio = footer visualmente independiente.

### 12. Jerarquía en Botones del Footer

Se agregó un parámetro `isPrimary` a `_buildActionButton`:

```dart
Widget _buildActionButton({
  // ...
  bool isPrimary = false,
}) {
  final Color fgColor;
  final Color bgColor;

  if (disabled) {
    fgColor = Colors.grey.shade400;
    bgColor = Colors.grey.shade100;
  } else if (isPrimary) {
    fgColor = colorScheme.primary;          // color lleno
    bgColor = colorScheme.primary.withValues(alpha: 0.12);  // fondo visible
  } else {
    fgColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.7);  // atenuado
    bgColor = colorScheme.surfaceContainerHighest.withValues(alpha: 0.4);
  }
  // ...
}
```

**Jerarquía visual resultante:**

| Botón | Rol | Color icono | Fondo | Peso texto |
|-------|-----|-------------|-------|------------|
| QR | Secundario | `onSurfaceVariant` 70% | `surfaceContainerHighest` 40% | w500 |
| Copiar | Secundario | `onSurfaceVariant` 70% | `surfaceContainerHighest` 40% | w500 |
| Compartir | Secundario | `onSurfaceVariant` 70% | `surfaceContainerHighest` 40% | w500 |
| **Editar** | **Principal** | **primary** | **primary 12%** | **w600** |

### 13. Animaciones de Botones

- `splashRadius: 20` en todos los `IconButton` del header
- `InkWell` con `borderRadius: BorderRadius.circular(14)` en los botones del footer (ya existente, preservado)
- `Material` widget con `color` definido en footer buttons para MD3 ripple (ya existente)

### 14. Transición al Abrir la Nota

Se creó un método estático en `NoteReaderPage`:

```dart
static Route<T> fadeScaleRoute<T>(Note note) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) =>
        NoteReaderPage(note: note),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOut),
          ),
          child: child,
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 220),
  );
}
```

**Uso en `home_page.dart`:**
```dart
// Antes:
Navigator.push(context, MaterialPageRoute(builder: (_) => NoteReaderPage(note: note)));
// Después:
Navigator.push(context, NoteReaderPage.fadeScaleRoute(note));
```

**Especificaciones:**
- Duración: 220 ms
- Escala: 97% → 100% (efecto zoom-in sutil)
- Opacidad: 0 → 1 (fade-in)
- Curva: `Curves.easeOut`
- Se usa en los 3 puntos de navegación: `home_page.dart` (x2) y `note_editor_page.dart`

### 15. Estado Vacío

```dart
Widget _buildContent(ColorScheme colorScheme) {
  if (_note.content.isEmpty) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 52),
        child: Text(
          'Sin contenido',
          style: TextStyle(
            fontSize: 14,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
  // ... contenido normal
}
```

**Comportamiento:** Si la nota no tiene contenido, muestra "Sin contenido" centrado con tipografía secundaria itálica. No rompe el layout.

### 16. Accesibilidad

| Elemento | Tooltip | Estado |
|----------|---------|--------|
| Back | `'Volver'` | ✅ Agregado |
| Play | `'Reproducir texto'` o `'Texto muy largo...'` | ✅ Ya existía |
| Aa | `'Cambiar tamaño de letra'` | ✅ Ya existía |
| Menú | `'Más opciones'` | ✅ Agregado |
| Footer (QR) | `'Compartir vía QR'` | ✅ Ya existía |
| Footer (Copiar) | `'Copiar texto'` | ✅ Agregado |
| Footer (Compartir) | `'Compartir como imagen'` | ✅ Agregado |
| Footer (Editar) | — | Hereda label |

### 17. Código No Modificado

Las siguientes funciones permanecen **exactamente igual** (solo se movieron de posición o se les cambió el llamado, no su lógica interna):

- `_shareAsImage()` — captura de pantalla + share
- `copyText()` — copia al portapapeles
- `_deleteNote()` — confirmación + eliminación
- `_cycleFontSize()` — ciclo de tamaños
- `_showQrSheet()` — bottom sheet con QR (colores actualizados a MD3)
- `PopScope` con `onPopInvokedWithResult` — navegación al salir

Servicios no tocados:
- `StorageService`
- `FirestoreService`
- `AuthService`
- `DatabaseHelper`
- `QrUtils`

### 18. Material Design 3

Todos los colores nuevos provienen exclusivamente del `ColorScheme`:

```
colorScheme.surface                    → fondos
colorScheme.onSurface                  → títulos, texto, iconos activos
colorScheme.onSurfaceVariant           → fechas, iconos secundarios
colorScheme.outlineVariant             → separadores, bordes
colorScheme.primary                    → acento primario, Editar, color continuity
colorScheme.primaryContainer           → badges
colorScheme.onPrimaryContainer         → texto en badges
colorScheme.surfaceContainerHighest    → fondos de botones secundarios
colorScheme.shadow                     → sombras (QR sheet)
colorScheme.error                      → errores, advertencias
```

**No se usan:**
- ❌ Colores hardcodeados (`Colors.white`, `Colors.black87`, etc.)
- ❌ `Colors.grey.shadeXXX` excepto para estados disabled

**Compatibilidad:** Todos los cambios funcionan con `Brightness.dark` sin modificaciones adicionales.

### 19. Continuidad Cromática

Se agregó una línea de acento que conecta visualmente la tarjeta de Home con el Reader:

```dart
Widget _buildColorAccent(ColorScheme colorScheme) {
  return Padding(
    padding: const EdgeInsets.only(left: 52, right: 20),
    child: Container(
      height: 1.5,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary.withValues(alpha: 0.07),
            Colors.transparent,
          ],
          stops: const [0.0, 0.3],
        ),
      ),
    ),
  );
}
```

**Ubicación:** Entre el header y la fecha, alineada con el inicio del texto (52px left).

**Efecto:** Una línea muy tenue del color primario que desaparece gradualmente hacia la derecha. Recuerda el degradado que aparece en las tarjetas de Home (donde se usa `colorScheme.primary.withValues(alpha: 0.10)` en la izquierda), creando continuidad visual entre ambas pantallas.

```
┌────────────────────────────────────┐
│ ←  Mi Nota            ▶  Aa  ⋮    │
│ ▓░░░                              │ ← línea de acento (primary, alpha 0.07)
│ 🕒 17 jul · 14:35                 │
│ ──────────────────────────────     │
│                                    │
│ Contenido...                       │
└────────────────────────────────────┘
```

---

## 4. Arquitectura de Animaciones

```
State<TickerProviderStateMixin>
│
├── _headerAnimCtrl (250ms, Curves.easeOut)
│   ├── _headerSlide  (Offset: -0.25 → 0)
│   └── _headerFade   (0 → 1)
│
├── _contentAnimCtrl (200ms, Curves.easeOut)
│   ├── _contentSlide (Offset: 0.05 → 0)
│   └── _contentFade  (0 → 1)
│
└── Timeline:
    t=0ms       → _headerAnimCtrl.forward()
    t=100ms     → _contentAnimCtrl.forward()
    t=250ms     → header visible
    t=300ms     → contenido visible (200ms después de su inicio)
```

### Dispose

Ambos AnimationControllers se limpian en `dispose()`:

```dart
@override
void dispose() {
  _headerAnimCtrl.dispose();
  _contentAnimCtrl.dispose();
  _scrollController.dispose();
  super.dispose();
}
```

---

## 5. Estructura Final del Layout

```dart
PopScope(
  Scaffold(
    backgroundColor: colorScheme.surface,
    body: SafeArea(
      child: Column(
        children: [
          // ── 1. Header animado ──
          FadeTransition(headerFade,
            SlideTransition(headerSlide,
              _buildHeaderRow(colorScheme, isTextTooLong)
            )
          ),

          // ── 2. Acento cromático (continuidad con Home) ──
          FadeTransition(headerFade,
            _buildColorAccent(colorScheme)
          ),

          // ── 3. Fecha elegante ──
          FadeTransition(headerFade,
            _buildDateRow(colorScheme)
          ),

          // ── 4. Separador con gradiente ──
          FadeTransition(contentFade,
            _buildGradientDivider(colorScheme)
          ),

          // ── 5. Contenido scrollable + animado ──
          Expanded(
            FadeTransition(contentFade,
              SlideTransition(contentSlide,
                Scrollbar(interactive, thumbInvisible,
                  SingleChildScrollView(physics, padding: LTRB(52,0,20,20),
                    _buildContent(colorScheme)
                  )
                )
              )
            )
          ),

          // ── 6. Separador fino ──
          _buildFooterSeparator(colorScheme),  // 0.5px
          const SizedBox(height: 8),           // 8px gap

          // ── 7. Footer ──
          _buildFooter(colorScheme),           // QR | Copiar | Compartir | Editar
        ],
      ),
    ),
  ),
)
```

---

## 6. Validación

| Herramienta | Resultado |
|-------------|-----------|
| `flutter analyze` | ✅ 0 errores, 0 warnings nuevos (3 pre-existentes en `home_page.dart`) |
| Code review | ✅ Sin issues críticos |
| Animaciones | ✅ 2 AnimationControllers, correcto dispose, secuenciadas |
| Material Design 3 | ✅ Todos los colores desde `ColorScheme` |
| Dark Mode | ✅ Compatible sin cambios adicionales |
| Funcionalidades | ✅ Play, Aa, Back, Footer, QR, Copy, Share, Edit, Delete intactas |
| Lógica de negocio | ✅ StorageService, Firestore, SQLite sin cambios |

---

## Referencias

- [Documento anterior: Rediseño UX/UI — NoteReaderPage](rediseno-note-reader-page.md)
- [Documentación de pantallas](pantallas.md)
- [Temas visuales](temas-visuales.md)
- [Arquitectura del proyecto](arquitectura.md)

---

*Documento actualizado: 17 de julio de 2026.*
*Inspirado en Google Keep, Apple Notes y Material Design 3.*
