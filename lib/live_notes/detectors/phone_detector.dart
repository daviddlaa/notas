import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/phone_result.dart';

/// Detector de números de teléfono.
///
/// Detecta formatos como:
/// - `+52 555 123 4567`
/// - `555-123-4567`
/// - `(555) 123-4567`
/// - `5551234567`
class PhoneDetector implements LiveNoteDetector {
  const PhoneDetector();

  // Patrón para detectar números de teléfono
  static final _phoneRegex = RegExp(
    r'(\+?\d{1,3}[\s.-]?)?'     // prefijo internacional opcional
    r'(\(?\d{2,4}\)?[\s.-]?)?'   // código de área opcional
    r'\d{2,4}[\s.-]?\d{2,4}[\s.-]?\d{2,4}', // número principal
  );

  @override
  bool shouldRun(String text) {
    // Debe tener al menos 7 dígitos consecutivos o con separadores
    return text.contains(RegExp(r'\d{7,}')) ||
        text.contains(RegExp(r'\d{3,}[\s.-]\d{3,}'));
  }

  @override
  LiveNoteResult? detect(String text) {
    final matches = _phoneRegex.allMatches(text);
    final phones = <String>{};

    for (final match in matches) {
      String phone = match.group(0)!.trim();
      // Remover puntuación al final
      phone = phone.replaceAll(RegExp(r'[.,;:!?]+$'), '');
      // Solo aceptar si tiene al menos 7 dígitos
      final digitCount = phone.replaceAll(RegExp(r'\D'), '').length;
      if (digitCount >= 7 && digitCount <= 15) {
        phones.add(phone);
      }
    }

    if (phones.isEmpty) return null;

    final sorted = phones.toList();

    return LiveNoteResult(
      type: LiveNoteType.phone,
      title: 'Teléfono${sorted.length > 1 ? 's' : ''}',
      subtitle: sorted.length == 1 ? sorted.first : '${sorted.length} números',
      icon: 0xe0cd, // Icons.phone_rounded
      priority: 50,
      data: PhoneResult(phoneNumbers: sorted),
    );
  }
}
