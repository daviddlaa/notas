import '../models/live_note_result.dart';

/// Interfaz base que todos los detectores de Live Notes deben implementar.
///
/// Cada detector analiza un texto y produce resultados estructurados.
/// El motor ([LiveNotesEngine]) ejecuta todos los detectores registrados.
///
/// ## Ciclo de vida de un detector en el pipeline
///
/// ```
/// 1. shouldRun(text)  → decisión rápida (O(1) o pasada ligera)
/// 2. detect(text)     → análisis completo solo si shouldRun retornó true
/// ```
///
/// Esto permite que el engine filtre rápidamente detectores que no aplican
/// al texto actual, ahorrando recursos.
///
/// ## Preparación para Isolates
///
/// Los detectores costosos (OCR, PDF, IA) pueden indicar que deben
/// ejecutarse en un isolate separado. La arquitectura actual es compatible
/// porque [LiveNoteResult] y [DetectorResult] son clases Dart puras
/// que pueden serializarse.
///
/// Para migrar un detector a isolate en el futuro:
///
/// ```dart
/// // Future.isolateCompatible (Dart 3.x+) permitirá marcar
/// // clases como compatibles con isolates.
/// ```
abstract class LiveNoteDetector {
  /// Decide rápidamente si vale la pena ejecutar [detect] en [text].
  ///
  /// Debe ser O(1) o una pasada extremadamente ligera.
  /// Si retorna `false`, [detect] NO será invocado.
  ///
  /// ## Ejemplos
  ///
  /// | Detector     | shouldRun retorna `true` si...           |
  /// |--------------|------------------------------------------|
  /// | Shopping     | el texto contiene al menos un dígito     |
  /// | Checklist    | existe `[ ]`, `[x]`, `•` o `- `          |
  /// | Date         | detecta "/", "-", "mañana", "hoy"       |
  /// | Calculator   | detecta "+", "-", "*", "/", "="         |
  /// | OCR          | siempre `true` (se decide internamente) |
  bool shouldRun(String text);

  /// Analiza el [text] y devuelve los resultados detectados.
  ///
  /// Debe ser O(n) en una sola pasada sobre las líneas.
  /// No debe usar expresiones regulares complejas repetidas.
  /// No debe usar recursividad.
  /// Debe ser puro Dart (sin dependencia de Flutter).
  ///
  /// Retorna `null` si no se detectó nada relevante.
  LiveNoteResult? detect(String text);
}
