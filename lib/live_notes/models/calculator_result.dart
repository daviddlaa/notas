import 'detector_result.dart';

/// Resultado del detector de calculadora.
///
/// Contiene la expresión matemática detectada y su resultado calculado.
class CalculatorResult extends DetectorResult {
  /// Expresión matemática original (ej: "2+2").
  final String expression;

  /// Resultado del cálculo (ej: 4.0).
  final double result;

  /// Representación formateada del resultado (ej: "4").
  final String formattedResult;

  const CalculatorResult({
    required this.expression,
    required this.result,
    required this.formattedResult,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalculatorResult &&
        other.expression == expression &&
        other.result == result &&
        other.formattedResult == formattedResult;
  }

  @override
  int get hashCode => Object.hash(expression, result, formattedResult);
}
