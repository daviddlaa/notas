import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/numbered_list_result.dart';

/// Detector de listas numeradas.
///
/// Detecta líneas con formato:
/// - `1. Comprar leche`
/// - `2. Hacer ejercicio`
/// - `a) Opción A`
/// - `b) Opción B`
/// - `I. Introducción`
/// - `II. Desarrollo`
///
/// ## Comportamiento
/// - Se requiere un mínimo de 3 items numerados consecutivos para activarse.
/// - Soporta números arábigos (1., 2., 3.), letras (a), b), c)) y
///   números romanos (I., II., III.).
/// - No detecta listas de un solo item para evitar falsos positivos
///   con enumeraciones sueltas.
///
/// ## Prioridad
/// 18 (justo antes que checklist explícito, porque las listas numeradas
/// tienden a ser más estructuradas).
class NumberedListDetector implements LiveNoteDetector {
  const NumberedListDetector();

  /// Regex para detectar prefijos de listas numeradas.
  /// Grupos: 1 = prefijo completo, 2 = contenido
  static final RegExp _numberedLine = RegExp(
    r'^\s*('
    r'(?:\d+\.)'          // 1. 2. 3. 10.
    r'|(?:[a-z]\))'       // a) b) c)
    r'|(?:[A-Z]\))'       // A) B) C)
    r'|(?:[ivxlcdm]+\.)'  // i. ii. iii. (romano minúscula)
    r'|(?:[IVXLCDM]+\.)'  // I. II. III. (romano mayúscula)
    r')\s+(.+)$',
  );

  /// Roman numeral values for sorting
  static const _romanValues = <String, int>{
    'i': 1, 'ii': 2, 'iii': 3, 'iv': 4, 'v': 5, 'vi': 6, 'vii': 7, 'viii': 8,
    'ix': 9, 'x': 10, 'xi': 11, 'xii': 12, 'xiii': 13, 'xiv': 14, 'xv': 15,
    'xvi': 16, 'xvii': 17, 'xviii': 18, 'xix': 19, 'xx': 20,
  };

  @override
  bool shouldRun(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    // Buscar 2+ líneas con formato numerado
    final lines = trimmed.split('\n');
    int count = 0;
    for (final rawLine in lines) {
      if (_numberedLine.hasMatch(rawLine.trim())) {
        count++;
        if (count >= 3) return true;
      }
    }
    return count >= 3;
  }

  @override
  LiveNoteResult? detect(String text) {
    final lines = text.split('\n');
    final items = <NumberedListItem>[];

    for (final rawLine in lines) {
      final match = _numberedLine.firstMatch(rawLine.trim());
      if (match == null) continue;

      final prefix = match.group(1)!.trim();
      final name = match.group(2)!.trim();
      if (name.isEmpty) continue;

      final index = _parseIndex(prefix);
      items.add(NumberedListItem(
        name: name,
        prefix: prefix,
        index: index,
      ));
    }

    if (items.length < 3) return null;

    // Determinar si hay items "completados" (con ✓ o [x] al inicio del nombre)
    int completedCount = 0;
    for (final item in items) {
      if (item.name.startsWith('✓') ||
          item.name.startsWith('[x]') ||
          item.name.startsWith('✅')) {
        completedCount++;
      }
    }

    final total = items.length;
    final subtitle = completedCount == total
        ? '✅ $total items'
        : '📋 $total items';

    return LiveNoteResult(
      type: LiveNoteType.numberedList,
      title: 'Lista numerada',
      subtitle: subtitle,
      icon: 0xf0cb, // Icons.format_list_numbered
      priority: 18,
      data: NumberedListResult(
        items: items,
        completedCount: completedCount,
        totalCount: total,
      ),
    );
  }

  /// Convierte un prefijo a un índice numérico para ordenar.
  int _parseIndex(String prefix) {
    // Números arábigos: "1." → 1
    final numberMatch = RegExp(r'^(\d+)\.$').firstMatch(prefix);
    if (numberMatch != null) {
      return int.parse(numberMatch.group(1)!);
    }

    // Letras: "a)" → 1, "b)" → 2
    final letterMatch = RegExp(r'^([a-zA-Z])\)$').firstMatch(prefix);
    if (letterMatch != null) {
      final ch = letterMatch.group(1)!;
      return ch.codeUnitAt(0) - (ch == ch.toUpperCase() ? 'A'.codeUnitAt(0) : 'a'.codeUnitAt(0)) + 1;
    }

    // Romanos
    final roman = prefix.replaceAll('.', '').toLowerCase();
    return _romanValues[roman] ?? 0;
  }
}
