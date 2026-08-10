import 'detector_result.dart';

/// Resultado del detector de listas numeradas.
///
/// Contiene los items numerados detectados (1., 2., a), b), I., II., etc.)
/// con su progreso (cuántos se han "completado" implícitamente).
///
/// En una lista numerada, el progreso se mide por cuántos items
/// tienen referencia cruzada (ej: "✓ 1." o "[x] 1.").
class NumberedListResult extends DetectorResult {
  /// Items numerados detectados.
  final List<NumberedListItem> items;

  /// Cantidad de items marcados como completados.
  final int completedCount;

  /// Cantidad total de items.
  final int totalCount;

  const NumberedListResult({
    required this.items,
    required this.completedCount,
    required this.totalCount,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NumberedListResult &&
        other.completedCount == completedCount &&
        other.totalCount == totalCount &&
        _listEquals(other.items, items);
  }

  static bool _listEquals(List<NumberedListItem> a, List<NumberedListItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(completedCount, totalCount, Object.hashAll(items));
}

/// Un item individual dentro de una lista numerada.
class NumberedListItem {
  /// El texto descriptivo del item (ej: "Comprar leche").
  final String name;

  /// El prefijo numérico o alfabético (ej: "1.", "a)", "I.").
  final String prefix;

  /// Índice numérico para ordenar (ej: 1, 2, 3 para "1.", "2.", "3.").
  final int index;

  const NumberedListItem({
    required this.name,
    required this.prefix,
    required this.index,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NumberedListItem &&
        other.name == name &&
        other.prefix == prefix &&
        other.index == index;
  }

  @override
  int get hashCode => Object.hash(name, prefix, index);
}
