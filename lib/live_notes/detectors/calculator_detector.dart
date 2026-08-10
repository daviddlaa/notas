import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/calculator_result.dart';

/// Detector de expresiones matemáticas simples.
///
/// Detecta operaciones aritméticas como:
/// - `2+2`, `10 - 3`, `5 * 4`, `20 / 2`
/// - `2+2*3`, `(2+2)*3`
/// - `10% de 200`, `10%200`
///
/// Ignora números sueltos sin operadores.
class CalculatorDetector implements LiveNoteDetector {
  const CalculatorDetector();

  static const _operators = {'+', '-', '*', '/', '%', 'x', 'X', '×', '÷'};

  @override
  bool shouldRun(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    // Buscar cualquier operador matemático
    for (var i = 0; i < trimmed.length; i++) {
      if (_operators.contains(trimmed[i])) return true;
    }
    return false;
  }

  @override
  LiveNoteResult? detect(String text) {
    final lines = text.split('\n');
    final results = <_CalcResult>[];

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final calc = _trySolve(line);
      if (calc != null) results.add(calc);
    }

    if (results.isEmpty) return null;

    final primary = results.first;
    final count = results.length;

    return LiveNoteResult(
      type: LiveNoteType.calculator,
      title: primary.formatted,
      subtitle: count > 1 ? '$count expresiones' : primary.expression,
      icon: 0xf1ec, // Icons.calculate_outlined
      priority: 30,
      data: CalculatorResult(
        expression: primary.expression,
        result: primary.result,
        formattedResult: primary.formatted,
      ),
    );
  }

  _CalcResult? _trySolve(String line) {
    // Intentar con paréntesis primero
    try {
      final result = _evaluateExpression(line);
      if (result != null && result.isFinite && !result.isNaN) {
        final formatted = result == result.roundToDouble()
            ? result.toInt().toString()
            : result.toStringAsFixed(2);
        return _CalcResult(
          expression: line,
          result: result,
          formatted: '$line = $formatted',
        );
      }
    } catch (_) {}
    return null;
  }

  /// Evalúa una expresión matemática simple usando shunting-yard.
  double? _evaluateExpression(String expr) {
    // Limpiar la expresión
    String clean = expr
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('x', '*')
        .replaceAll('X', '*')
        .replaceAll(' ', '');

    // Manejar porcentajes: "10% de 200" o "10%200"
    final percentMatch = RegExp(r'^(\d+(?:\.\d+)?)%\s*(?:de\s+)?(\d+(?:\.\d+)?)$')
        .firstMatch(clean);
    if (percentMatch != null) {
      final num1 = double.parse(percentMatch.group(1)!);
      final num2 = double.parse(percentMatch.group(2)!);
      return num1 * num2 / 100.0;
    }

    // Evaluar usando math_expressions simple (shunting-yard para +-*/)
    return _shuntingYard(clean);
  }

  double? _shuntingYard(String expr) {
    final output = <double>[];
    final operators = <String>[];
    int i = 0;

    bool applyOp(String op, double b, double a) {
      switch (op) {
        case '+': output.add(a + b); return true;
        case '-': output.add(a - b); return true;
        case '*': output.add(a * b); return true;
        case '/':
          if (b == 0) return false;
          output.add(a / b);
          return true;
        default: return false;
      }
    }

    int precedence(String op) {
      if (op == '+' || op == '-') return 1;
      if (op == '*' || op == '/') return 2;
      return 0;
    }

    while (i < expr.length) {
      final ch = expr[i];

      if (ch == '(') {
        operators.add('(');
        i++;
      } else if (ch == ')') {
        while (operators.isNotEmpty && operators.last != '(') {
          final op = operators.removeLast();
          if (output.length < 2) return null;
          final b = output.removeLast();
          final a = output.removeLast();
          if (!applyOp(op, b, a)) return null;
        }
        if (operators.isEmpty) return null;
        operators.removeLast(); // quitar '('
        i++;
      } else if (ch == '+' || ch == '-' || ch == '*' || ch == '/') {
        while (operators.isNotEmpty && operators.last != '(' &&
            precedence(operators.last) >= precedence(ch)) {
          final op = operators.removeLast();
          if (output.length < 2) return null;
          final b = output.removeLast();
          final a = output.removeLast();
          if (!applyOp(op, b, a)) return null;
        }
        // Manejar número negativo al inicio o después de operador
        if (ch == '-' && (i == 0 || _isOp(expr[i - 1]))) {
          i++;
          final numStr = _readNumber(expr, i);
          if (numStr == null) return null;
          output.add(-double.parse(numStr));
          i += numStr.length;
          continue;
        }
        operators.add(ch);
        i++;
      } else if ((ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) || ch == '.') {
        final numStr = _readNumber(expr, i);
        if (numStr == null) return null;
        output.add(double.parse(numStr));
        i += numStr.length;
      } else {
        i++; // saltar caracteres desconocidos
      }
    }

    while (operators.isNotEmpty) {
      final op = operators.removeLast();
      if (op == '(') return null;
      if (output.length < 2) return null;
      final b = output.removeLast();
      final a = output.removeLast();
      if (!applyOp(op, b, a)) return null;
    }

    if (output.length != 1) return null;
    return output.first;
  }

  bool _isOp(String ch) => '+-*/(%'.contains(ch);

  String? _readNumber(String expr, int start) {
    int end = start;
    while (end < expr.length &&
        ((expr[end].codeUnitAt(0) >= 48 && expr[end].codeUnitAt(0) <= 57) || expr[end] == '.')) {
      end++;
    }
    if (end == start) return null;
    final num = expr.substring(start, end);
    if (num == '.' || num.isEmpty) return null;
    return num;
  }
}

class _CalcResult {
  final String expression;
  final double result;
  final String formatted;

  const _CalcResult({
    required this.expression,
    required this.result,
    required this.formatted,
  });
}
