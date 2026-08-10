/// Preprocesador de texto para el Live Notes Engine.
///
/// Normaliza el texto antes de que los detectores lo analicen,
/// garantizando que el engine siempre trabaje con texto limpio y consistente.
///
/// ## Operaciones
///
/// 1. **Trim** — elimina espacios al inicio y final.
/// 2. **Normalizar espacios** — reemplaza múltiples espacios/tabs por uno solo.
/// 3. **Normalizar saltos** — reemplaza 3+ saltos de línea consecutivos por
///    doble salto (preserva párrafos).
///
/// ## Nota
///
/// Este módulo es puramente Dart y no depende de Flutter, lo que permite
/// ejecutarlo en isolates si fuera necesario (OCR, PDF, IA).
///
/// ## Pipeline
///
/// ```
/// Texto original
///   │
///   ▼ trim()
///   ▼ replaceAll(espacios múltiples → simple)
///   ▼ replaceAll(3+ saltos → doble salto)
///   │
///   ▼
/// Texto normalizado
/// ```
class TextPreprocessor {
  TextPreprocessor._();

  /// Normaliza el [text] para el análisis de detectores.
  ///
  /// El orden de las operaciones es importante para evitar
  /// resultados inconsistentes entre detectores.
  ///
  /// Retorna el texto original si está vacío.
  static String preprocess(String text) {
    if (text.isEmpty) return text;

    return text
        .trim()
        .replaceAll(RegExp(r'[ \t]+'), ' ') // espacios múltiples → simple
        .replaceAll(RegExp(r'\n{3,}'), '\n\n'); // 3+ saltos → doble salto
  }
}
