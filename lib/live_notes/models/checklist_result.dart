import 'detector_result.dart';
import 'detected_item.dart';

/// Resultado del detector de checklists.
///
/// Contiene la lista de tareas detectadas con su estado (pendiente/completado).
class ChecklistResult extends DetectorResult {
  /// Ítems detectados en el checklist.
  final List<ChecklistItem> items;

  /// Cantidad de tareas completadas.
  final int completedCount;

  /// Cantidad total de tareas.
  final int totalCount;

  const ChecklistResult({
    required this.items,
    required this.completedCount,
    required this.totalCount,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChecklistResult &&
        other.completedCount == completedCount &&
        other.totalCount == totalCount &&
        _listEquals(other.items, items);
  }

  static bool _listEquals(List<ChecklistItem> a, List<ChecklistItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(completedCount, totalCount, Object.hashAll(items));
}

/// Un ítem individual dentro de un checklist.
class ChecklistItem extends DetectedItem {
  /// Indica si la tarea está completada.
  final bool isChecked;

  const ChecklistItem({
    required super.name,
    required this.isChecked,
    super.value = 0,
    super.unit = '',
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChecklistItem &&
        other.isChecked == isChecked &&
        other.name == name &&
        other.value == value &&
        other.unit == unit;
  }

  @override
  int get hashCode => Object.hash(name, value, unit, isChecked);
}
