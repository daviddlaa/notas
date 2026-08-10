import 'detector_result.dart';

/// Resultado del detector de recordatorios/fechas.
///
/// Contiene las fechas y eventos detectados en el texto.
class ReminderResult extends DetectorResult {
  /// Lista de fechas/eventos detectados.
  final List<ReminderItem> items;

  const ReminderResult({required this.items});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReminderResult && _listEquals(other.items, items);
  }

  static bool _listEquals(List<ReminderItem> a, List<ReminderItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(items);
}

/// Un evento o fecha detectado.
class ReminderItem {
  /// Descripción del evento (ej: "Reunión mañana").
  final String description;

  /// Fecha formateada para mostrar (ej: "29 jul 2026").
  final String formattedDate;

  /// Texto original de la fecha detectada (ej: "mañana", "2026-07-29").
  final String originalText;

  const ReminderItem({
    required this.description,
    required this.formattedDate,
    required this.originalText,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReminderItem &&
        other.description == description &&
        other.formattedDate == formattedDate &&
        other.originalText == originalText;
  }

  @override
  int get hashCode => Object.hash(description, formattedDate, originalText);
}
