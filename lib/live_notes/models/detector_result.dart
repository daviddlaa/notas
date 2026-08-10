/// Clase base abstracta para todos los resultados de detectores.
///
/// Cada detector debe crear su propia clase concreta que extienda [DetectorResult].
///
/// ## Beneficios
///
/// - **Type-safety**: no más `dynamic` en [LiveNoteResult.data].
/// - **Extensible**: nuevos resultados solo requieren extender esta clase.
/// - **Aislable**: las clases concretas pueden serializarse para ejecución
///   en isolates (OCR, PDF, IA).
///
/// ## Ejemplo
///
/// ```dart
/// class ShoppingResult extends DetectorResult {
///   final List<DetectedItem> items;
///   final double total;
///   ...
/// }
/// ```
abstract class DetectorResult {
  const DetectorResult();
}
