# Auditoría y Propuesta de Rediseño UX/UI — NoteEditorPage

> **Documento de Diseño v1.0**
> Fecha: Julio 2026
> Estado: ⏸️ Pendiente de aprobación — NO implementar aún

---

## Índice

1. [Filosofía de Diseño](#1-filosofía-de-diseño)
2. [Diagnóstico: Problemas del Editor Actual](#2-diagnóstico-problemas-del-editor-actual)
3. [Anatomía del Nuevo Lenguaje Visual](#3-anatomía-del-nuevo-lenguaje-visual)
4. [Análisis Detallado por Componente](#4-análisis-detallado-por-componente)
   - 4.1 Header — ¿AppBar o Header personalizado?
   - 4.2 Distribución de la pantalla
   - 4.3 Campo del título
   - 4.4 Área de escritura
   - 4.5 Keyboard UX
   - 4.6 Barra inferior (Footer)
   - 4.7 Acciones y jerarquía
5. [Inspiración Externa](#5-inspiración-externa)
   - 5.1 Google Keep
   - 5.2 Apple Notes
   - 5.3 Simplenote
6. [Verificación Material Design 3](#6-verificación-material-design-3)
7. [Consistencia Cross-Screen](#7-consistencia-cross-screen)
8. [Mockups ASCII y Wireframes](#8-mockups-ascii-y-wireframes)
9. [Comparativa Antes / Después](#9-comparativa-antes--después)
10. [Beneficios UX](#10-beneficios-ux)
11. [Riesgos y Mitigaciones](#11-riesgos-y-mitigaciones)
12. [Plan de Implementación por Etapas](#12-plan-de-implementación-por-etapas)

---

## 1. Filosofía de Diseño

El rediseño del NoteEditorPage debe responder a una pregunta central:

> **¿Cómo se siente escribir aquí?**

No se trata solo de editar texto. Se trata de crear. El editor debe ser la pantalla más íntima, más fluida y más placentera de toda la aplicación.

### Principios rectores

| Principio | Aplicación al Editor |
|---|---|
| **Sin fricción** | El teclado aparece, el cursor parpadea, las teclas responden. Sin Card, sin sombras, sin contenedores blancos. El contenido es lo único que importa. |
| **Continuidad visual** | El editor debe sentirse como una extensión natural del Reader. Mismo header, mismo padding, mismo lenguaje. La transición Editar → Leer debe ser imperceptible. |
| **Jerarquía silenciosa** | Sin AppBar. Sin botones ruidosos. Las acciones viven en un footer limpio. El foco está en el texto. |
| **Respeto por el contenido** | Título grande. Cuerpo con altura de línea generosa. Tipografía legible. Espacio para respirar. |
| **Escribir es crear** | El auto-guardado es instantáneo. No hay botón "Guardar" que interrumpa el flujo. La nota se salva sola mientras escribes. |

### El Editor como destino final

El NoteEditorPage debe ser **la pantalla más agradable de usar** de toda la app. Porque es donde el usuario crea. Donde plasma sus ideas. La pantalla donde más tiempo pasa.

> **Si el Home invita a explorar y el Reader invita a consumir, el Editor debe invitar a crear.**

---

## 2. Diagnóstico: Problemas del Editor Actual

He identificado **8 problemas** en la implementación actual (`note_editor_page.dart`):

### ❌ Problema 1: AppBar innecesaria

```dart
appBar: AppBar(
  title: Text(isEditing ? 'Editar Apunte' : 'Nuevo Apunte'),
  centerTitle: true,
  elevation: 0,
),
```

**Impacto**: La AppBar roba ~56px verticales que podrían ser para escribir. El título "Editar Apunte" es ruido visual — el usuario ya sabe que está editando. El Reader eliminó la AppBar; el Editor debe seguir el mismo patrón.

### ❌ Problema 2: Card blanca con sombra

```dart
Container(
  padding: const EdgeInsets.all(24),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    boxShadow: [BoxShadow(blurRadius: 20, ...)],
  ),
  ...
)
```

**Impacto**: El contenido está encerrado en una caja con sombra que:
- Consume 24px de padding a cada lado (48px total)
- Añade 20px de padding vertical dentro de la Card (40px total)
- La sombra es visualmente pesada
- Rompe con el Reader que NO usa Card para el contenido

**Contraste**: El Reader usa `SelectableText` con padding `fromLTRB(52, 0, 20, 20)` — sin Card, sin sombra.

### ❌ Problema 3: Título en badge

```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  decoration: BoxDecoration(
    color: colorScheme.primaryContainer,
    borderRadius: BorderRadius.circular(8),
  ),
  child: TextField(...)
)
```

**Impacto**: El título parece una etiqueta, no un título de documento. Es inconsistente con el Reader, donde el título es texto plano grande (22px, w700).

### ❌ Problema 4: Fechas visibles durante la edición

```dart
Text('Creado: ${_formatDate(_createdAt!)}')
Text('Modificado: ${_formatDate(_updatedAt!)}')
```

**Impacto**: Durante la edición, las fechas distraen. El usuario no necesita saber cuándo se creó/modificó mientras está escribiendo. Es información que pertenece al Reader, no al Editor.

### ❌ Problema 5: Divider visual innecesario

```dart
const Divider()
```

**Impacto**: Una línea horizontal separando título de contenido que añade ruido visual. En el Reader, el separator es un gradiente sutil.

### ❌ Problema 6: Footer sobrecargado

```dart
Row(children: [Pegar, Deshacer, Guardar])
```

**Impacto**: 3 botones grandes en el footer que compiten por atención. "Guardar" debería ser automático. "Pegar" y "Deshacer" pueden ser más pequeños o estar en un menú contextual.

### ❌ Problema 7: Sin auto-guardado

El usuario debe presionar "Guardar" explícitamente. Esto:
- Interrumpe el flujo de escritura
- Riesgo de perder cambios si el usuario cierra la app sin guardar
- No es consistente con apps modernas

### ❌ Problema 8: Sin animaciones de entrada

El Editor aparece sin transición. El Reader tiene animaciones secuenciadas (header → contenido). El Editor debería tener al menos una transición de entrada similar.

---

## 3. Anatomía del Nuevo Lenguaje Visual

Basado en el Reader y Home rediseñados:

| Atributo | Reader | Home (Card) | Lo que dicta para Editor |
|---|---|---|---|
| AppBar | ❌ No tiene | ✅ Tiene (con drawer) | ❌ No debe tener |
| Sombra en contenedor | ❌ Sin sombras | ❌ Cards sin sombras | ❌ Sin sombras |
| Título | Text plano, 22px, w700 | Text en card, 14px, w600 | Text plano, 24px, w700 |
| Padding contenido | `fromLTRB(52, 0, 20, 20)` | `fromLTRB(16)` (card) | 52px izquierdo (consistencia) |
| Footer | 4 botones, 14px radius | N/A | 3-4 botones, mismo estilo |
| Animaciones | Fade + Slide (secuenciado) | Bounce (color selector) | Fade + Slide (secuenciado) |
| Separador | Gradiente tenue | 0.5px línea | Gradiente tenue |
| Fecha | Smart date (abajo del header) | Smart date (en card) | No mostrar durante edición |
| Borde en acciones | `borderRadius: 14`, fondo con alpha | InkWell con ripple | Mismo que Reader |

---

## 4. Análisis Detallado por Componente

### 4.1 Header — ¿AppBar o Header personalizado?

**Decisión: ❌ Eliminar AppBar. ✅ Header personalizado idéntico al Reader.**

**Justificación:**

El Reader ya estableció el patrón: sin AppBar, header integrado con:

```
[←]  Título de la nota    [iconos...]
```

**¿Por qué copiar exactamente el Reader?** Porque:
1. **Continuidad**: Al navegar Reader → Editor, el header no cambia. No hay salto visual.
2. **Consistencia**: Misma anatomía = misma aplicación.
3. **Ahorro vertical**: 56px recuperados para contenido.

**Variante propia para el Editor** — la diferencia sutil:

| Elemento | Reader | Editor |
|---|---|---|
| Título | `Text` estático (no editable aquí) | `TextField` (el título se edita tocándolo) |
| Iconos derecha | Play, Aa, ⋮ | No hay Play/Aa (no aplican). En su lugar: ⋮ (menú) |
| Back | Vuelve al Home | Vuelve al Reader (o Home si es nueva) |

### 4.2 Distribución de la pantalla

```
┌──────────────────────────────────┐
│  ←   NOTA001                ⋮   │  ← Header (igual que Reader)
│  ── gradiente tenue ──          │  ← Separador
│                                  │
│  [Título editable]               │  ← El título se edita in-place
│                                  │
│  ── gradiente tenue ──          │  ← Separador (opcional, entre título y cuerpo)
│                                  │
│  Contenido editable...           │  ← Área de escritura
│  líneas interminables...         │     Sin contenedor, sin sombra
│  hasta donde el usuario          │     Mismo padding que Reader (52px izq)
│  quiera escribir...              │
│                                  │
│                                  │
│  ── línea fina ──               │  ← Separador del footer
│  [📋]  [↩]  [⋯]  [✓]          │  ← Footer: Pegar, Deshacer, Menú, Guardar
└──────────────────────────────────┘
```

### 4.3 Campo del título

**Decisión: Título tipo documento, NO como badge.**

| Aspecto | Actual (❌) | Propuesto (✅) |
|---|---|---|
| Apariencia | Badge con `primaryContainer` | Texto plano, mismo estilo que Reader |
| Tamaño | 14px | **24px** (más grande que Reader porque es editable) |
| Peso | `bold` | `w700` |
| Padding | Encerrado en Container | `EdgeInsets.zero` (sin borde, sin fondo) |
| Comportamiento | `TextField` con `InputBorder.none` | `TextField` transparente, sin decoración |
| Placeholder | "Título del apunte" | "Sin título" (como Apple Notes) |

**¿Debe sentirse como un TextField o como el título de un documento?**
→ **Como el título de un documento.** El usuario no debería "notar" que está en un campo de texto. El cursor debe aparecer cuando toca, pero visualmente debe ser indistinguible del título estático del Reader.

### 4.4 Área de escritura

**Propuesta de refinamiento:**

| Atributo | Actual | Propuesto | Justificación |
|---|---|---|---|
| Padding lateral | 24px (Card) | **52px izquierdo** | Consistencia con Reader |
| Padding superior | 24px (Card) | **12px** | Menos espacio después del título |
| Padding inferior | 24px (Card) | **24px** | Para que no choque con el teclado/isla |
| Tamaño de letra | 20px | **18px-20px** (ajustable) | 18px para escritura cómoda, 20px para lectura |
| Altura de línea (height) | 1.8 | **1.7** | 1.7 es el estándar MD3 para cuerpo de texto |
| Color de texto | `Colors.black87` | `colorScheme.onSurface` | Usar el colorScheme, no hardcode |
| Font family | Predeterminada | `Theme.of(context).textTheme.bodyLarge` | Usar la jerarquía tipográfica del tema |

### 4.5 Keyboard UX

**Análisis de comportamiento actual:**

1. **Scroll**: `SingleChildScrollView` envuelve todo — correcto, debe mantener.
2. **Padding inferior**: No hay padding adicional cuando el teclado está abierto. Las últimas líneas pueden quedar ocultas.
3. **Focus**: No hay autofocus al abrir el Editor. El usuario debe tocar el campo para empezar a escribir.
4. **Cursor**: No se gestiona el cursor al pegar texto.

**Propuesta:**

| Aspecto | Comportamiento propuesto |
|---|---|
| Autofocus | ✅ **Sí** en el contenido (no en el título). Si es nota nueva, autofocus en contenido. Si es edición, autofocus donde estaba (al final del contenido). |
| Scroll | El scroll debe ser **Bouncing** en iOS, **Clamping** en Android (como el Reader) |
| Padding inferior | `MediaQuery.of(context).viewInsets.bottom + 24px` para que el teclado nunca tape el contenido |
| Teclado | `TextInputAction.newline` para que Enter sea salto de línea (no "siguiente campo") |
| Cursor al pegar | Mover cursor al final del texto pegado |

### 4.6 Barra inferior (Footer)

**Análisis de la barra actual:**

```dart
Row(children: [
  [Pegar],  // secondaryContainer
  [Deshacer], // primary con 10% alpha
  [Guardar], // primary sólido
])
```

**Problemas:**
1. **3 botones del mismo tamaño** — no hay jerarquía visual
2. "Guardar" es innecesario si hay auto-guardado
3. "Pegar" y "Deshacer" son acciones de edición, podrían ser más compactas
4. El footer ocupa ~80px verticales con padding

**Propuesta de evolución:**

```
┌──────────────────────────────────────┐
│  [📋 Pegar]     [↩ Deshacer]     [⋮]│
└──────────────────────────────────────┘
```

Donde:
- **📋 Pegar**: Botón compacto con icono + texto, secundario
- **↩ Deshacer**: Botón compacto, se habilita solo si hay historial
- **⋮ Menú**: PopupMenuButton con opciones adicionales (Compartir, Eliminar, etc.)

Y **Guardar** se vuelve implícito (auto-guardado al:
- Perder foco
- Navegar hacia atrás
- Cada 3 segundos si hay cambios)

### 4.7 Acciones y jerarquía

**¿Dónde vive cada acción?**

| Acción | Ubicación Propuesta | Prioridad |
|---|---|---|
| Guardar | **Auto-guardado** (implícito) | No necesita botón |
| Pegar | Footer (visible) | Alta (uso frecuente) |
| Deshacer | Footer (visible, contextual) | Alta (solo si hay historial) |
| Compartir | Menú ⋮ (overflow) | Media |
| Eliminar | Menú ⋮ (overflow, rojo) | Baja (acción destructiva) |
| Copiar todo | Menú ⋮ (overflow) | Baja |
| Convertir | Menú ⋮ (overflow) | Baja |
| Tamaño de letra | Menú ⋮ (overflow) | Baja |
| Historial de cambios | Menú ⋮ (overflow) | Baja |

**Regla**: No más de 3 botones visibles en el footer. El resto vive en el menú.

---

## 5. Inspiración Externa

### 5.1 Google Keep — Qué adoptar

| Elemento | Cómo lo hace Keep | Cómo adaptarlo |
|---|---|---|
| **Edición sin AppBar** | Keep no tiene AppBar en el editor. Solo un header mínimo. | ✅ Ya adoptado (sin AppBar) |
| **Auto-guardado silencioso** | Keep guarda automáticamente sin indicador visual | ✅ Implementar auto-guardado sin feedback visual |
| **Toolbar contextual** | Aparece solo cuando seleccionas texto (B/I/U) | ⏳ No implementar ahora (futura iteración) |
| **Título como placeholder** | "Título" aparece como hint, no como badge | ✅ Implementar: hint "Sin título" en lugar de badge |
| **Sin Card contenedora** | El contenido fluye sin bordes ni sombras | ✅ Ya decidido |
| **Footer minimalista** | Solo iconos pequeños (Pin, Recordatorio, Color, ⋮) | ✅ Footer compacto con iconos |

### 5.2 Apple Notes — Qué hace mejor

| Elemento | Cómo lo hace Apple Notes | Cómo adaptarlo |
|---|---|---|
| **Transición fluida** | No hay "pantalla de editor" separada. La nota se expande in-place desde la lista. | ⏳ Fuera de alcance ahora, pero mantenerlo en mente |
| **Formato en línea** | Negritas, listas, títulos con atajos de teclado | ⏳ Futura iteración |
| **Línea de separación título/cuerpo** | Una línea sutil separa el título del contenido | ✅ Implementar separador gradiente como el Reader |
| **Fecha oculta** | No muestra metadatos mientras editas | ✅ No mostrar fechas en el Editor |
| **Deshacer ilimitado** | Shake para deshacer | 📱 En Android+iOS, el deshacer con botón es más universal |

### 5.3 Simplenote — Simplicidad como religión

| Elemento | Cómo lo hace Simplenote | Cómo adaptarlo |
|---|---|---|
| **Lista + Editor en una vista** | No hay separación. Todo es una lista de texto. | ⏳ Estructuralmente diferente |
| **Sin barra de herramientas** | Zero botones de formato. Solo texto. | ✅ El footer debe ser mínimo |
| **Versiones (slip)** | Historial de versiones accesible | ✅ Menú ⋮ → "Historial de cambios" |
| **Sin ruido visual** | Sin colores, sin imágenes, sin sombras | ✅ Sin Card, sin badge, sin sombras |

---

## 6. Verificación Material Design 3

### Tipografía

| Elemento | Tamaño propuesto | MD3 Token | ¿Cumple? |
|---|---|---|---|
| Título (editable) | 24px | `headlineSmall` (24px) | ✅ |
| Cuerpo de texto | 18px | `bodyLarge` (16px) + 2px | ⚠️ Ligeramente mayor, justificado por legibilidad en móvil |
| Footer (labels) | 11px | `labelSmall` (11px) | ✅ |
| Smart date | 11px | `labelSmall` (11px) | ✅ |

### Spacing (Padding)

| Elemento | Valor propuesto | MD3 guideline |
|---|---|---|
| Padding lateral izquierdo | 52px | 16-24px estándar, pero 52px es consistente con Reader |
| Padding entre título y contenido | 8px | 8-16px |
| Espaciado entre items del footer | 8px | 8px |
| Touch target mínimo | 48px | ✅ (los IconButton tienen 48px) |

### Elevation

| Elemento | Elevación |
|---|---|
| Contenedor de contenido | 0 (sin sombra, sin Card) |
| Footer | 0 (separado por línea, no sombra) |
| Botones del footer | 0 (flat, con color de fondo) |

### ColorScheme

Todo debe usar `Theme.of(context).colorScheme` — no colores hardcodeados:
- `colorScheme.onSurface` para texto
- `colorScheme.onSurfaceVariant` para hints
- `colorScheme.primary` para acentos
- `colorScheme.surface` para fondos

**Estado actual viola esto**: Usa `Colors.black87` y `Colors.white` hardcodeados.

### Accesibilidad

| Requisito | Estado |
|---|---|
| Touch targets ≥ 48px | ✅ Todos los IconButton |
| Contraste de color | ✅ `onSurface` sobre `surface` cumple WCAG AA |
| Texto escalable | ✅ Usa `TextStyle` sin tamaños fijos en pixeles (relativos) |

---

## 7. Consistencia Cross-Screen

### Comparativa del lenguaje visual actual

| Elemento | Home | Reader | Editor (actual) | Editor (propuesto) |
|---|---|---|---|---|
| AppBar | ✅ Tiene | ❌ No tiene | ✅ Tiene (❌) | ❌ No tiene ✅ |
| Card/sombra | ❌ No tiene | ❌ No tiene | ✅ Sombra (❌) | ❌ No tiene ✅ |
| Título estilo | Normal | 22px w700 | Badge (❌) | 24px w700 ✅ |
| Padding contenido | 16px | 52px izq | 24px card (❌) | 52px izq ✅ |
| Footer | N/A | 4 botones | 3 botones grandes (❌) | 3-4 botones compactos ✅ |
| Animaciones | Highlight | Fade+Slide | ❌ No tiene | Fade+Slide ✅ |
| Separadores | 0.5px línea | Gradiente | Divider (❌) | Gradiente ✅ |
| Fechas | Smart date | Smart date | Fecha completa (❌) | No mostrar ✅ |
| ColorScheme | ✅ Usa | ✅ Usa | ❌ Hardcodea colores | ✅ Usa |

### ¿El editor actual rompe el lenguaje visual?

**Sí, rotundamente.** Es la pantalla más inconsistente de las tres.

1. Es la **única** con Card y sombras
2. Es la **única** con AppBar (junto con Home, pero Home sí la necesita para el drawer)
3. Es la **única** que hardcodea colores
4. Es la **única** sin animaciones
5. Es la **única** cuyo título tiene tratamiento visual diferente (badge vs texto plano)

---

## 8. Mockups ASCII y Wireframes

### 8.1 Wireframe — Editor de nota nueva

```
┌─────────────────────────────────┐
│ Status bar                      │
│ ←   Sin título             ⋮   │ ← Header sin AppBar
│ ════ gradiente tenue ════════ │ ← Separador
│                                 │
│ |                               │ ← Cursor parpadeando aquí
│ |                               │    (autofocus al abrir)
│ |                               │
│ |                               │
│ |                               │
│ |                               │
│ |                               │
│ |                               │
│ |                               │
│ |                               │
│ ─────────────────────────────── │ ← Línea footer
│ [📋 Pegar]  [↩]             ⋮ │ ← Footer compacto
└─────────────────────────────────┘
```

### 8.2 Wireframe — Editor con contenido

```
┌─────────────────────────────────┐
│ Status bar                      │
│ ←   NOTA001               ⋮   │ ← Título editable
│ ════ gradiente tenue ════════ │
│                                 │
│ 📝 El día de hoy aprendí que   │ ← Contenido a 18-20px
│ la mejor forma de organizar    │    altura de línea 1.7
│ mis apuntes es...              │
│                                 │
│ 1. Escribir todo lo que sé     │
│ 2. Editarlo después             │
│ 3. Repetir                     │
│                                 │
│                                 │
│ ─────────────────────────────── │
│ [📋 Pegar]  [↩ Deshacer X]  ⋮ │
└─────────────────────────────────┘
```

### 8.3 Flujo de interacción completo

```
Home ──→ Reader ──→ Editor
  │         │          │
  │         │          ├── Auto-guardado cada 3s si hay cambios
  │         │          ├── ← Back → Reader (con cambios)
  │         │          └── ⋮ Menú → Compartir, Eliminar, Copiar, etc.
  │         │
  │         └── Footer "Editar" → Editor
  │
  └── FAB "+" → Editor (nueva nota)
       │
       └── Auto-guardado → Reader (navegación automática)
```

### 8.4 Animaciones de entrada (secuenciadas)

| Frame | Tiempo | Evento |
|---|---|---|
| Frame 0 | 0ms | Pantalla en blanco |
| Frame 1 | 50ms | Header fade + slide desde arriba (←, título, ⋮) |
| Frame 2 | 80ms | Separador gradiente aparece |
| Frame 3 | 120ms | Contenido fade + slide desde abajo (5%) |

Mismas animaciones que el Reader, mismas duraciones. Consistencia total.

---

## 9. Comparativa Antes / Después

| Aspecto | Antes (Actual) | Después (Propuesto) |
|---|---|---|
| **Header** | AppBar con "Editar Apunte" | Header tipo Reader: ← título ⋮ |
| **Título** | Badge con `primaryContainer`, 14px | Texto plano, 24px, w700 |
| **Contenedor** | Card blanca con sombra 20px | Sin contenedor, flujo libre |
| **Padding contenido** | 24px (encerrado en Card) | 52px izquierdo (como Reader) |
| **Fechas** | Visibles durante edición | Ocultas (información de lectura) |
| **Separadores** | `Divider()` opaco | Gradiente tenue |
| **Footer** | 3 botones grandes (Pegar, Deshacer, Guardar) | Compacto (Pegar, Deshacer, ⋮) |
| **Guardado** | Manual (botón) | Automático (cada 3s + al salir) |
| **Colores** | Hardcodeados (`Colors.black87`, `Colors.white`) | `colorScheme.onSurface`, `colorScheme.surface` |
| **Animaciones** | ❌ No tiene | ✅ Fade + Slide secuenciado |
| **Autofocus** | ❌ No tiene | ✅ Sí, en contenido |
| **Teclado padding** | ❌ No gestiona | ✅ `viewInsets.bottom + 24px` |

---

## 10. Beneficios UX

1. **+56px de espacio vertical** al eliminar AppBar (≈10% más de área de escritura)
2. **-30% de ruido visual** al eliminar Card, badge, fechas, divider opaco
3. **Flujo continuo** Reader ↔ Editor sin saltos visuales
4. **Sin riesgo de pérdida** con auto-guardado
5. **Menos fatiga** con altura de línea y tipografía optimizadas
6. **Mayor accesibilidad** usando `colorScheme` en lugar de colores hardcodeados
7. **Experiencia premium** con animaciones de entrada

---

## 11. Riesgos y Mitigaciones

| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|
| Auto-guardado conflictivo con la edición | Baja | Medio | Usar timer de 3s + guardado al perder foco. No interrumpir nunca la escritura. |
| Usuarios confundidos sin botón Guardar visible | Media | Medio | Mostrar indicador sutil (punto verde) cuando hay cambios sin guardar. Opcional. |
| Pérdida de funcionalidad (QR, Compartir desde editor) | Baja | Alto | Mover al menú ⋮. No perder ninguna funcionalidad actual. |
| Padding de 52px muy grande en pantallas pequeñas | Media | Bajo | Usar `MediaQuery` para reducir padding en pantallas <360px |

---

## 12. Plan de Implementación por Etapas

### 🟢 Etapa 1 — Base visual (sin cambios funcionales)

- [ ] Eliminar AppBar, reemplazar por header tipo Reader
- [ ] Eliminar Card contenedora y sombras
- [ ] Cambiar padding a 52px izquierdo (consistente)
- [ ] Convertir título de badge a texto plano 24px w700
- [ ] Reemplazar `Divider` por gradiente tenue
- [ ] Ocultar fechas durante edición

### 🟡 Etapa 2 — ColorScheme y tipografía

- [ ] Reemplazar colores hardcodeados por `colorScheme`
- [ ] Ajustar `TextStyle` del contenido (18px, height 1.7)
- [ ] Usar tipografía del tema (`bodyLarge`, `headlineSmall`)
- [ ] Agregar `ScrollPhysics` según plataforma

### 🔵 Etapa 3 — Auto-guardado y smart save

- [ ] Implementar auto-guardado con timer de 3s (solo si hay cambios)
- [ ] Auto-guardar al navegar hacia atrás (`PopScope`)
- [ ] Mantener botón Guardar en menú ⋮ como fallback

### 🟣 Etapa 4 — Animaciones

- [ ] Agregar `AnimationController` para header (fade + slide)
- [ ] Agregar `AnimationController` para contenido (fade + slide)
- [ ] Secuenciar: header → separador → contenido

### 🟠 Etapa 5 — Keyboard UX refinado

- [ ] Autofocus en contenido al abrir
- [ ] Padding inferior dinámico con `viewInsets`
- [ ] Scroll Bouncing en iOS, Clamping en Android

### ⚪ Etapa 6 — Footer rediseñado

- [ ] Compactar botones (mismo estilo que Reader)
- [ ] Mover acciones secundarias al menú ⋮
- [ ] Mantener exactamente la misma funcionalidad

---

## Resumen Ejecutivo

El NoteEditorPage actual es la pantalla **más inconsistente** de la aplicación. Rompe 5 de los 7 patrones visuales establecidos por el Reader y el Home.

La propuesta de rediseño lo alinea completamente con el nuevo lenguaje visual:

| Pantalla | Estado |
|---|---|
| Home | ✅ Rediseñado |
| Reader | ✅ Rediseñado |
| **Editor** | **❌ Pendiente → Propuesto arriba** |

El resultado será un editor **sin fricción, sin ruido, que se siente como una extensión natural del Reader**, donde el usuario puede concentrarse en lo único que importa: **escribir**.

---

> ⏸️ **Este documento está pendiente de aprobación. NO implementar hasta revisión conjunta.**
