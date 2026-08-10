/// Representa un ítem individual detectado dentro de un resultado.
///
/// Ejemplo: un producto en una lista de compras, un número en una calculadora.
class DetectedItem {
  /// Nombre o descripción del ítem.
  final String name;

  /// Valor asociado (precio, cantidad, etc.).
  final double value;

  /// Unidad del valor (ej: '$', 'USD', 'kg', 'uds').
  final String unit;

  const DetectedItem({
    required this.name,
    required this.value,
    this.unit = '',
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DetectedItem &&
        other.name == name &&
        other.value == value &&
        other.unit == unit;
  }

  @override
  int get hashCode => Object.hash(name, value, unit);

  @override
  String toString() => 'DetectedItem($name, $value$unit)';
}
