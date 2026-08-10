import '../detectors/live_note_detector.dart';
import '../detectors/shopping_detector.dart';
import '../detectors/calculator_detector.dart';
import '../detectors/checklist_detector.dart';
import '../detectors/reminder_detector.dart';
import '../detectors/url_detector.dart';
import '../detectors/phone_detector.dart';
import '../detectors/email_detector.dart';
import '../detectors/numbered_list_detector.dart';

/// Registro centralizado de detectores para el Live Notes Engine.
///
/// El motor ([LiveNotesEngine]) nunca conoce detectores específicos.
/// Solo recorre la colección proporcionada por el registry.
///
/// ## Principio
///
/// "Programa hacia una interfaz, no hacia una implementación."
/// El engine no sabe qué detectores existen, solo que todos implementan
/// [LiveNoteDetector].
///
/// ## Uso básico
///
/// ```dart
/// final registry = DetectorRegistry.defaultDetectors;
/// final engine = LiveNotesEngine(registry: registry);
/// ```
///
/// ## Extensibilidad
///
/// Para agregar un nuevo detector:
///
/// ```dart
/// DetectorRegistry(
///   detectors: [
///     ShoppingDetector(),
///     CalculatorDetector(),
///     ChecklistDetector(),
///   ],
/// );
/// ```
///
/// Sin modificar el engine ni el registry.
class DetectorRegistry {
  final List<LiveNoteDetector> _detectors;

  /// Crea un registry con la lista de detectores proporcionada.
  ///
  /// [detectors] debe contener al menos un detector. Si está vacía,
  /// el análisis retornará siempre una lista vacía, lo cual es válido
  /// (el engine no falla).
  const DetectorRegistry({required List<LiveNoteDetector> detectors})
      : _detectors = detectors;

  /// Retorna los detectores predeterminados de la aplicación.
  ///
  /// Incluye: Shopping, Calculator, Checklist, Reminder,
  /// URL, Phone y Email detectors.
  static DetectorRegistry get defaultDetectors {
    return const DetectorRegistry(
      detectors: [
        ShoppingDetector(),
        ChecklistDetector(),
        ReminderDetector(),
        CalculatorDetector(),
        UrlDetector(),
        PhoneDetector(),
        EmailDetector(),
        NumberedListDetector(),
      ],
    );
  }

  /// Retorna una lista inmutable de todos los detectores registrados.
  List<LiveNoteDetector> get all => List.unmodifiable(_detectors);

  /// Retorna la cantidad de detectores registrados.
  int get length => _detectors.length;

  @override
  String toString() => 'DetectorRegistry(detectors: $length)';
}
