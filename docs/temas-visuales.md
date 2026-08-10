# Temas Visuales (UI/UX)

## Sistema de Colores

La app ofrece **8 temas de color** basados en Material Design 3. Cada color se usa como `seedColor` para `ColorScheme.fromSeed()`.

| # | Nombre | Color | Hex | Default |
|---|---|---|---|---|
| 0 | Teal Cyan | ████ | `#009688` | ✅ |
| 1 | Ocean Blue | ████ | `#2196F3` | |
| 2 | Sunset Coral | ████ | `#FF7043` | |
| 3 | Forest Green | ████ | `#4CAF50` | |
| 4 | Lavender | ████ | `#7E57C2` | |
| 5 | Sunrise Orange | ████ | `#FF9800` | |
| 6 | Rose Pink | ████ | `#EC407A` | |
| 7 | Slate Gray | ████ | `#607D8B` | |

### Persistencia

El color seleccionado se guarda en `SharedPreferences` bajo la clave `colorIndex`:

```dart
// Guardar
prefs.setInt('colorIndex', index);

// Cargar
prefs.getInt('colorIndex') ?? AppTheme.getDefaultColorIndex(); // default: 0
```

### ThemeData generado

```dart
ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: color,
    brightness: Brightness.light,    // Solo modo claro
  ),
  appBarTheme: AppBarTheme(centerTitle: true, elevation: 0),
  cardTheme: CardThemeData(
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.grey.shade50,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  ),
)
```

---

## Estilo Visual Consistente

### Badges de Título
- Fondo: `colorScheme.primaryContainer`
- Texto: `colorScheme.onPrimaryContainer`
- Border radius: 8px
- Padding: 12px horizontal, 6px vertical
- Font: 14px, bold

### Tarjetas (Cards)
- Fondo blanco
- Sombra suave (`Colors.black.withValues(alpha: 0.08)`)
- Border radius: 16-20px
- Barra de color left (4px, color primary)

### Textos
- Contenido: 14px, `Colors.grey.shade700`, height 1.4
- Fechas: 12px, `Colors.grey.shade500`
- Editor: 20px, `Colors.black87`, height 1.8

### Iconos
- Usan `CupertinoIcons` (estilo iOS) en toda la app
- Algunos ejemplos: `doc_text`, `bars`, `gear`, `search`, `pin`, `trash`, `play_circle`, `pencil`

### Espaciado
- Padding general: 16-24px
- Entre tarjetas: 12px
- Bottom sheet: uso de `SafeArea`

---

## Selector de Color (`_ColorSelectorWidget`)

Widget independiente con estado propio para evitar problemas de reconstrucción.

### Animaciones
- **Entrada:** `TweenAnimationBuilder` con `Curves.easeOutBack` (300ms)
- **Círculos:** Animación escalonada con 50ms de delay entre cada uno
- **Nombre:** `AnimatedSwitcher` con `ValueKey` para transición suave

### Diseño
- Círculos de 44x44 con sombra proporcional al color
- Border blanco de 3px en el seleccionado
- Check mark blanco dentro del círculo seleccionado
- Sombra con blur y spread para efecto de brillo
- Nombre del color centrado debajo de los círculos

---

## Tipografía

| Uso | Tamaño | Peso | Color |
|---|---|---|---|
| Título app | 32px | Bold | Primary |
| Título sección | 20px | Bold | Primary |
| Badge título | 12-14px | Bold | onPrimaryContainer |
| Contenido nota | 14-20px | Normal | Black87 / Grey700 |
| Fechas | 12px | Normal | Grey500 |
| Botones | 16px | Normal | Varía |

---

## Estados de UI

### Pantalla vacía
- Icono grande (80px) semitransparente
- Texto descriptivo "No hay apuntes"
- Subtítulo "Toca el botón + para crear uno"

### Búsqueda sin resultados
- Icono de búsqueda grande
- Texto "No se encontraron resultados"

### Loading
- `CircularProgressIndicator` centrado

### Error
- Contenedor `Colors.red.shade50` con texto en `Colors.red.shade700`
- Solo en LoginPage

---

## Animaciones

| Animación | Ubicación | Detalle |
|---|---|---|
| Escale con bounce | Selector de color | `easeOutBack`, 300ms |
| Escalonada por item | Círculos de color | 50ms delay, `easeOut` |
| Switcher de texto | Nombre del color | `AnimatedSwitcher`, 200ms |
| Container animado | Círculo seleccionado | `AnimatedContainer`, 200ms |
| Scroll linear | Note Player | `Curves.linear` |
| Sombra dinámica | Círculo seleccionado | Blur + spread animados |

---

## Modo Oscuro

**No implementado.** La app solo usa `Brightness.light`.

Para implementarlo, se necesitaría:
1. Agregar `Brightness.dark` al ThemeData
2. Toggle en el selector de configuración
3. Persistir la preferencia en SharedPreferences
