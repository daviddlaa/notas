# Rediseño UX/UI — NoteReaderPage (Eliminación de AppBar y estilo Google Keep)

**Fecha:** 17 de julio de 2026
**Archivo afectado:** `lib/screens/note_reader_page.dart`
**Inspiración:** Google Keep (hoja de notas sin AppBar, tipografía limpia, minimalismo)
**Objetivo:** Eliminar la AppBar tradicional y convertir la pantalla en una hoja de notas moderna donde toda la superficie pertenece al contenido.

---

## Tabla de Contenidos

1. [Filosofía de Diseño](#1-filosofía-de-diseño)
2. [Resumen de Cambios](#2-resumen-de-cambios)
3. [Detalle por Elemento](#3-detalle-por-elemento)
   - [3.1 Eliminación de AppBar](#31-eliminación-de-appbar)
   - [3.2 Nuevo Encabezado Integrado](#32-nuevo-encabezado-integrado)
   - [3.3 Título Único](#33-título-único)
   - [3.4 Eliminar Nota en Menú Contextual](#34-eliminar-nota-en-menú-contextual)
   - [3.5 Fecha Discreta + Separador Sutil](#35-fecha-discreta--separador-sutil)
   - [3.6 Eliminación de Tarjeta (Card Container)](#36-eliminación-de-tarjeta-card-container)
   - [3.7 Tipografía y Espaciado](#37-tipografía-y-espaciado)
   - [3.8 Material Design 3](#38-material-design-3)
4. [Estructura Final de la Pantalla](#4-estructura-final-de-la-pantalla)
5. [Comparativa Antes / Después](#5-comparativa-antes--después)
6. [Validación](#6-validación)

---

## 1. Filosofía de Diseño

La pantalla debe transmitir estas sensaciones:

- **Pertenece a la nota** — no hay barras ni elementos ajenos al contenido
- **Moderna** — Google Keep como referencia: limpio, sin decoración innecesaria
- **Eficiente** — el contenido comienza más arriba, aprovecha mejor la pantalla
- **Legible** — tipografía clara, jerarquía visual definida, mucho espacio en blanco
- **Consistente** — mismo lenguaje visual que el resto de la app (Material Design 3)

---

## 2. Resumen de Cambios

| Elemento | Antes (AppBar tradicional) | Después (Hoja moderna) |
|----------|---------------------------|------------------------|
| **AppBar** | `AppBar` con título centrado | ❌ Eliminada completamente |
| **Encabezado** | AppBar separada del contenido | ✅ Integrado como primer bloque del contenido |
| **Título** | Aparecía **2 veces** (AppBar + badge dentro del contenido) | ✅ Aparece **1 sola vez** en el header |
| **Back** | Back automático del `AppBar` | ✅ `IconButton` manual alineado a la izquierda del header |
| **Delete** | Botón `trash` visible en AppBar | ✅ Movido al menú `⋮` (PopupMenuButton) |
| **Play (TTS)** | `IconButton` en AppBar | ✅ Mismo botón, misma posición relativa |
| **Aa (tamaño)** | `IconButton` en AppBar | ✅ Mismo botón, misma posición relativa |
| **Menú `⋮`** | ❌ No existía | ✅ Nuevo `PopupMenuButton` con opción "Eliminar nota" |
| **Fecha** | Dentro del contenido (en badge area) | ✅ Debajo del header, en tipografía secundaria 12px |
| **Separador** | `Divider` genérico (1px) | ✅ `Divider` sutil de 0.5px con color `outlineVariant` |
| **Contenedor contenido** | `Container` con shadow, border radius, bg blanco | ✅ Sin contenedor — contenido directo sobre el fondo |
| **Padding horizontal header** | 4px | ✅ 20px (alineado con fecha y contenido) |
| **Screenshot (compartir)** | Capturaba título + fecha + contenido en tarjeta | ✅ Captura solo el contenido (texto puro) |

---

## 3. Detalle por Elemento

### 3.1 Eliminación de AppBar

**Antes:**
```dart
Scaffold(
  appBar: AppBar(
    title: Text(_note.title),
    centerTitle: true,
    elevation: 0,
    actions: [ /* Play, Delete, Aa */ ],
  ),
  body: Column(children: [ /* contenido */ ]),
)
```

**Después:**
```dart
Scaffold(
  backgroundColor: colorScheme.surface,
  body: SafeArea(
    child: Column(children: [ /* header, date, divider, content, footer */ ]),
  ),
)
```

**Justificación:**
- `AppBar` eliminado por completo — ni `PreferredSize` ni `SliverAppBar`
- La hoja comienza inmediatamente después del `SafeArea`
- No hay dos encabezados: todo pertenece a la nota
- `backgroundColor: colorScheme.surface` añadido para soporte de Dark Mode

### 3.2 Nuevo Encabezado Integrado

**Estructura visual:**
```
←  Título de la nota            ▶︎  Aa  ⋮
```

**Implementación:**
```dart
Padding(
  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
  child: Row(
    children: [
      // Back (CupertinoIcons.back)
      IconButton(onPressed: popUntilFirst),
      SizedBox(width: 4),
      // Title (Expanded, ellipsis, 22px w700)
      Expanded(child: Text(title, maxLines: 1, overflow: ellipsis)),
      // Play (CupertinoIcons.play_circle, deshabilitado si >500 chars)
      IconButton(onPressed: navigateToPlayer),
      // Aa (CupertinoIcons.textformat_size)
      IconButton(onPressed: cycleFontSize),
      // Menu (Icons.more_vert)
      PopupMenuButton(items: [Eliminar nota]),
    ],
  ),
)
```

**Reglas:**
- Flecha Back alineada a la izquierda
- Título dentro de `Expanded` con `TextOverflow.ellipsis`
- Botones alineados a la derecha (Play, Aa, ⋮)
- Todo en una única fila

### 3.3 Título Único

**Antes:** El título aparecía en dos lugares:
1. En la `AppBar` como título centrado
2. Dentro del contenido como un badge con `primaryContainer`

**Después:** El título aparece **exactamente una vez** en el header integrado.

**Justificación:**
- Elimina redundancia visual
- Reduce confusión (¿cuál título es el real?)
- El contenido empieza más arriba, sin elementos repetidos

### 3.4 Eliminar Nota en Menú Contextual

**Antes:** Botón `CupertinoIcons.trash` visible siempre en la AppBar.

**Después:**
```dart
PopupMenuButton<String>(
  icon: const Icon(Icons.more_vert),
  onSelected: (value) {
    if (value == 'delete') {
      _deleteNote();  // misma lógica, nueva ubicación
    }
  },
  itemBuilder: (context) => [
    const PopupMenuItem(
      value: 'delete',
      child: Row(
        children: [
          Icon(Icons.delete_outline, color: Colors.red, size: 20),
          SizedBox(width: 8),
          Text('Eliminar nota', style: TextStyle(color: Colors.red)),
        ],
      ),
    ),
  ],
)
```

**Nota:** La lógica de `_deleteNote()` **no se modificó**. Solo cambió su acceso: de botón directo a opción de menú.

### 3.5 Fecha Discreta + Separador Sutil

**Fecha:**
```dart
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 20),
  child: Align(
    alignment: Alignment.centerLeft,
    child: Text(
      _formatDate(_note.createdAt),
      style: TextStyle(
        fontSize: 12,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
    ),
  ),
)
```

**Separador:**
```dart
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 20),
  child: Divider(
    height: 20,
    thickness: 0.5,
    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
  ),
)
```

| Elemento | Especificación |
|----------|---------------|
| Fecha tamaño | 12 px |
| Fecha color | `onSurfaceVariant` con 70% opacidad |
| Divider thickness | 0.5 px |
| Divider color | `outlineVariant` con 40% opacidad |
| Divider height | 20 (espacio total, no solo la línea) |
| Padding horizontal | 20 px (consistente con header y contenido) |

### 3.6 Eliminación de Tarjeta (Card Container)

**Antes:**
```dart
Screenshot(
  controller: _screenshotController,
  child: Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          blurRadius: 20,
          color: Colors.black.withValues(alpha: 0.08),
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge de título
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(_note.title, style: ...),
        ),
        // Fecha
        Text('Creado: ${_formatDate(_note.createdAt)}', style: ...),
        // Divider
        const Divider(),
        // Contenido
        SelectableText(_note.content, style: ...),
      ],
    ),
  ),
)
```

**Después:**
```dart
Expanded(
  child: SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
    child: Screenshot(
      controller: _screenshotController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            _note.content,
            style: TextStyle(
              fontSize: _fontSize,
              height: 1.8,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    ),
  ),
)
```

**Cambios clave:**
- ❌ Sin `Container` con shadow/border radius/color blanco
- ❌ Sin badge de título duplicado
- ❌ Sin fecha dentro del contenido (ahora está en el header)
- ❌ Sin `Divider` dentro del contenido (ahora está en el header)
- ✅ Solo `Column` → `SelectableText` — el contenido respira
- ✅ Color heredado de `colorScheme.onSurface` (Dark Mode ready)
- ✅ `Screenshot` captura solo el texto puro (ideal para compartir)

### 3.7 Tipografía y Espaciado

| Elemento | Tamaño | Peso | Color |
|----------|--------|------|-------|
| Título (header) | 22 px | `w700` (bold) | `onSurface` |
| Fecha | 12 px | regular | `onSurfaceVariant` (70% alpha) |
| Contenido | Variable (18/22/26 px según lógica Aa) | regular | `onSurface` |

**Espaciados:**
| Ubicación | Valor |
|-----------|-------|
| Padding horizontal header | 20 px |
| Gap entre back y título | 4 px |
| Padding horizontal fecha | 20 px |
| Padding horizontal divider | 20 px |
| Divider height | 20 px |
| Padding content top (desde divider) | 8 px |
| Padding content horizontal | 20 px |
| Padding content bottom | 20 px |

### 3.8 Material Design 3

Todos los colores provienen del `ColorScheme` del tema activo:
- `colorScheme.surface` — fondo del Scaffold
- `colorScheme.onSurface` — título y contenido
- `colorScheme.onSurfaceVariant` — fecha (con alpha reducido)
- `colorScheme.outlineVariant` — divider (con alpha reducido)
- `colorScheme.primary` — iconos activos
- `Colors.grey.shade400` — icono Play deshabilitado

No se usan colores fijos. Compatible con Dark Mode si se implementa.

---

## 4. Estructura Final de la Pantalla

```dart
PopScope(
  canPop: false,
  onPopInvokedWithResult: (didPop, result) {
    if (!didPop) Navigator.popUntil(context, (route) => route.isFirst);
  },
  child: Scaffold(
    backgroundColor: colorScheme.surface,
    body: SafeArea(
      child: Column(
        children: [
          // ── Header: Back · Title · Play · Aa · Menu ──
          Padding(horizontal: 20,
            child: Row(children: [Back, Title, Play, Aa, Menu])
          ),

          // ── Date ──
          Padding(horizontal: 20,
            child: Align(Text(formattedDate, 12px, secondary))
          ),

          // ── Subtle Divider ──
          Padding(horizontal: 20,
            child: Divider(thickness: 0.5, subtle)
          ),

          // ── Content (scrollable + screenshot) ──
          Expanded(
            child: SingleChildScrollView(
              child: Screenshot(
                controller: _screenshotController,
                child: Column(
                  SelectableText(_note.content, fontSize: _fontSize)
                ),
              ),
            ),
          ),

          // ── Footer (sin cambios) ──
          _buildFooter(colorScheme),  // QR, Copiar, Compartir, Editar
        ],
      ),
    ),
  ),
)
```

---

## 5. Comparativa Antes / Después

### Antes (con AppBar y tarjeta)

```
┌────────────────────────────────┐
│  ←   Mi Nota      ▶  🗑  Aa   │ ← AppBar
├────────────────────────────────┤
│                                │
│  ┌─── shadow ─────────────────┐│
│  │                            ││
│  │ ┌──────────────────────┐   ││
│  │ │   MI NOTA (badge)    │   ││ ← título DUPLICADO
│  │ └──────────────────────┘   ││
│  │ 🕐 17/07/2026 14:30       ││
│  │ ────────────────────────   ││
│  │                            ││
│  │ Contenido de la nota...    ││
│  │                            ││
│  └────────────────────────────┘│
│                                │
│  [ QR ] [ Copiar ] [ Comp ] [Editar] ← Footer
└────────────────────────────────┘
```

### Después (sin AppBar, estilo Google Keep)

```
┌────────────────────────────────┐
│ ←  Mi Nota         ▶  Aa  ⋮   │ ← Header integrado (22px bold)
│ 17/07/2026 14:30               │ ← Fecha secundaria (12px)
│ ─────────────────────────────── │ ← Divider 0.5px
│                                │
│ Contenido de la nota...        │ ← Contenido puro, sin tarjeta, sin badge
│                                │
│                                │ ← Mucho espacio en blanco
│                                │
│ [ QR ] [ Copiar ] [ Comp ] [Editar] ← Footer (sin cambios)
└────────────────────────────────┘
```

### Diferencias clave

| Aspecto | Antes | Después |
|---------|-------|---------|
| ¿Se siente una app? | Sí, AppBar tradicional | No, se siente una hoja |
| ¿Cuántas veces aparece el título? | 2 veces | 1 vez |
| ¿Dónde está Eliminar? | Botón visible | Menú ⋮ |
| ¿El contenido tiene tarjeta? | Sí, Container con shadow | No |
| ¿El contenido comienza arriba? | No (AppBar + padding) | Sí |
| ¿Aprovecha más la pantalla? | No | Sí (~40px ganados) |

---

## 6. Validación

| Herramienta | Resultado |
|-------------|-----------|
| `flutter analyze lib/screens/note_reader_page.dart` | ✅ 0 errores, 0 warnings |
| Code review | ✅ Aprobado. Sin issues críticos |
| Funcionalidades preservadas | ✅ Play, Aa, Back, Footer, QR, Copy, Share, Edit, Delete |
| Lógica de negocio | ✅ Sin cambios (StorageService, Firestore, SQLite, navegación intactos) |
| Dark Mode ready | ✅ Todos los colores vía `colorScheme` |
| Accesibilidad | ✅ Ripple, InkWell, Tooltips preservados |

---

## Notas Técnicas

### Lo que NO cambió

- `_buildFooter()` — idéntico al original
- `_buildActionButton()` — idéntico al original
- `_showQrSheet()` — idéntico al original
- `_deleteNote()` — idéntico al original (solo cambió su llamado: menú en vez de botón)
- `_shareAsImage()` — idéntico al original
- `_cycleFontSize()` — idéntico al original
- StorageService, FirestoreService, AuthService — sin cambios
- Navegación con `PopScope` y `popUntil` — sin cambios

### Screenshot (Compartir como imagen)

El `ScreenshotController` ahora captura **solo el contenido** (SelectableText) en vez de la tarjeta completa. La imagen compartida será texto puro sin el título ni la fecha. Esto es más limpio y evita la duplicación del título en la imagen.

---

*Documento actualizado: 17 de julio de 2026.*
*Diseño inspirado en Google Keep, implementado con Material Design 3.*
