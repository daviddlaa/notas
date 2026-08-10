import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/email_result.dart';

/// Detector de direcciones de email.
///
/// Detecta emails como:
/// - `usuario@ejemplo.com`
/// - `user.name@dominio.co.uk`
class EmailDetector implements LiveNoteDetector {
  const EmailDetector();

  static final _emailRegex = RegExp(
    r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  );

  @override
  bool shouldRun(String text) {
    return text.contains('@');
  }

  @override
  LiveNoteResult? detect(String text) {
    final matches = _emailRegex.allMatches(text);
    final emails = <String>{};

    for (final match in matches) {
      final email = match.group(0)!.trim();
      emails.add(email);
    }

    if (emails.isEmpty) return null;

    final sorted = emails.toList();

    return LiveNoteResult(
      type: LiveNoteType.email,
      title: 'Email${sorted.length > 1 ? 's' : ''}',
      subtitle: sorted.length == 1 ? sorted.first : '${sorted.length} direcciones',
      icon: 0xe0be, // Icons.email_outlined
      priority: 60,
      data: EmailResult(emails: sorted),
    );
  }
}
