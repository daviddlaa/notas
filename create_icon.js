const { PNG } = require('pngjs');
const fs = require('fs');

// ─── Configuración ───────────────────────────────────────────────────────────
const SIZE = 512;
const PAD = 52;              // Margen alrededor de la nota
const RADIUS = 44;           // Radio de esquinas redondeadas
const FOLD = 120;            // Tamaño de la esquina doblada
const LINE_INSET = 0.18;     // Distancia desde borde izq para línea de texto
const LINE_WIDTH = 0.40;     // Ancho de la línea de texto (fracción del ancho)
const LINE_Y = 0.42;         // Posición Y de la línea de texto

// Paleta de colores
const COLORS = {
  // Teal Cyan — color primario por defecto
  primary: { r: 0x00, g: 0x96, b: 0x88 },
  // Off-white cálido para el papel
  paper: { r: 0xFF, g: 0xFA, b: 0xF0 },
  // Línea de texto muy sutil
  line: { r: 0xE0, g: 0xD8, b: 0xC8 },
  // Fondo del icono (mismo tono que el papel)
  background: { r: 0xFF, g: 0xFA, b: 0xF0 },
  // Sombra sutil del papel
  shadow: { r: 0xD0, g: 0xC8, b: 0xB8 },
};

// ─── Geometría ───────────────────────────────────────────────────────────────

function isInsideRoundedRect(x, y, left, top, right, bottom, r) {
  // Cuerpo central (rectángulo interior)
  if (x >= left && x <= right && y >= top + r && y <= bottom - r) return true;
  if (x >= left + r && x <= right - r && y >= top && y <= bottom) return true;

  // Esquina superior izquierda
  if (x < left + r && y < top + r) {
    const dx = x - (left + r);
    const dy = y - (top + r);
    return dx * dx + dy * dy <= r * r;
  }
  // Esquina superior derecha
  if (x > right - r && y < top + r) {
    const dx = x - (right - r);
    const dy = y - (top + r);
    return dx * dx + dy * dy <= r * r;
  }
  // Esquina inferior izquierda
  if (x < left + r && y > bottom - r) {
    const dx = x - (left + r);
    const dy = y - (bottom - r);
    return dx * dx + dy * dy <= r * r;
  }
  // Esquina inferior derecha (la que se dobla)
  if (x > right - r && y > bottom - r) {
    const dx = x - (right - r);
    const dy = y - (bottom - r);
    return dx * dx + dy * dy <= r * r;
  }

  return false;
}

function isBelowFoldLine(x, y, foldStartX, foldStartY, foldEndX, foldEndY) {
  // Producto cruzado para determinar lado de la línea
  // cross > 0 → a la izquierda de la línea dirigida (hacia arriba-derecha)
  // cross < 0 → a la derecha (hacia la esquina inferior-derecha)
  return (x - foldStartX) * (foldEndY - foldStartY) -
         (y - foldStartY) * (foldEndX - foldStartX) < 0;
}

// ─── Generador de icono ──────────────────────────────────────────────────────

function generateIcon(path, size, isForeground) {
  const png = new PNG({ width: size, height: size });
  const left = PAD;
  const top = PAD;
  const right = size - PAD;
  const bottom = size - PAD;
  const foldLineX1 = right - FOLD;
  const foldLineY1 = bottom;
  const foldLineX2 = right;
  const foldLineY2 = bottom - FOLD;
  const noteWidth = right - left;
  const noteHeight = bottom - top;

  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const idx = (size * y + x) << 2;
      let r, g, b, a;

      // Evaluar geometría
      const inRoundedRect = isInsideRoundedRect(x, y, left, top, right, bottom, RADIUS);
      const inBoundingBox  = x >= left && x <= right && y >= top && y <= bottom;
      const belowFold     = isBelowFoldLine(x, y, foldLineX1, foldLineY1, foldLineX2, foldLineY2);

      // Un píxel es parte del icono si:
      //   - Arriba del doblez → debe estar dentro del rounded rect
      //   - Abajo del doblez  → debe estar dentro de la huella rectangular del papel
      //   Esto asegura que el triángulo de color primario llene toda la esquina
      const inIcon = belowFold ? inBoundingBox : inRoundedRect;

      if (inIcon) {
        if (belowFold) {
          // Esquina doblada → color primario
          r = COLORS.primary.r;
          g = COLORS.primary.g;
          b = COLORS.primary.b;
          a = 255;
        } else {
          // Cuerpo de la nota → off-white
          r = COLORS.paper.r;
          g = COLORS.paper.g;
          b = COLORS.paper.b;
          a = 255;

          // Línea de texto decorativa
          const lineTop = top + noteHeight * LINE_Y;
          const lineBottom = lineTop + 4;
          const lineLeft = left + noteWidth * LINE_INSET;
          const lineRight = left + noteWidth * (LINE_INSET + LINE_WIDTH);

          if (y >= lineTop && y <= lineBottom &&
              x >= lineLeft && x <= lineRight) {
            // Línea principal de texto
            r = COLORS.line.r;
            g = COLORS.line.g;
            b = COLORS.line.b;
          }

          // Segunda línea de texto (más corta, debajo)
          const line2Top = lineBottom + 10;
          const line2Bottom = line2Top + 4;
          const line2Right = left + noteWidth * (LINE_INSET + LINE_WIDTH * 0.65);

          if (y >= line2Top && y <= line2Bottom &&
              x >= lineLeft && x <= line2Right) {
            r = COLORS.line.r;
            g = COLORS.line.g;
            b = COLORS.line.b;
          }
        }
      } else {
        if (isForeground) {
          // Foreground: fondo transparente
          r = g = b = 0;
          a = 0;
        } else {
          // Background: color sólido
          r = COLORS.background.r;
          g = COLORS.background.g;
          b = COLORS.background.b;
          a = 255;

          // Sombra muy sutil alrededor del icono
          // Usar bounding box + fold line para cercanía al icono
          const blurSize = 16;
          const expandedLeft   = left - blurSize;
          const expandedTop    = top - blurSize;
          const expandedRight  = right + blurSize;
          const expandedBottom = bottom + blurSize;

          if (x >= expandedLeft && x <= expandedRight &&
              y >= expandedTop  && y <= expandedBottom) {
            const dx = Math.max(0, left - x, x - right);
            const dy = Math.max(0, top - y, y - bottom);
            const dist = Math.sqrt(dx * dx + dy * dy);
            if (dist < blurSize && dist > 0) {
              const t = dist / blurSize;
              r = Math.round(COLORS.shadow.r + (COLORS.background.r - COLORS.shadow.r) * t);
              g = Math.round(COLORS.shadow.g + (COLORS.background.g - COLORS.shadow.g) * t);
              b = Math.round(COLORS.shadow.b + (COLORS.background.b - COLORS.shadow.b) * t);
            }
          }
        }
      }

      png.data[idx] = r;
      png.data[idx + 1] = g;
      png.data[idx + 2] = b;
      png.data[idx + 3] = a;
    }
  }

  const dir = path.substring(0, path.lastIndexOf('\\'));
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
  fs.writeFileSync(path, PNG.sync.write(png));
  console.log('✓ Created ' + path);
}

// ─── Ejecución ───────────────────────────────────────────────────────────────

const BASE = 'C:\\Users\\david\\Desktop\\notas';

// Foreground (fondo transparente) para adaptive icon
generateIcon(BASE + '\\assets\\icon_foreground.png', SIZE, true);

// Background + icon completo para iOS y Android no-adaptive
generateIcon(BASE + '\\assets\\icon.png', SIZE, false);

console.log('\n✅ Iconos generados correctamente.');
console.log('Ejecuta ahora: flutter pub run flutter_launcher_icons');
