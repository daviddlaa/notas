import 'detector_result.dart';
import 'detected_item.dart';

/// Resultado específico del detector de compras.
///
/// Contiene la lista de productos detectados, el total calculado
/// y la moneda más usada en la lista.
///
/// Extiende [DetectorResult] para garantizar type-safety en toda
/// la cadena de análisis del Live Notes Engine.
class ShoppingResult extends DetectorResult {
  /// Lista de productos detectados.
  final List<DetectedItem> items;

  /// Suma total de todos los precios.
  final double total;

  /// Moneda detectada (ej: '', '\$', 'USD').
  final String currency;

  const ShoppingResult({
    required this.items,
    required this.total,
    required this.currency,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ShoppingResult &&
        other.total == total &&
        other.currency == currency &&
        _listEquals(other.items);
  }

  bool _listEquals(List<DetectedItem> other) {
    if (items.length != other.length) return false;
    for (var i = 0; i < items.length; i++) {
      if (items[i] != other[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(total, currency, Object.hashAll(items));

  @override
  String toString() =>
      'ShoppingResult(items: ${items.length}, total: $total $currency)';
}
