import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/url_result.dart';

/// Detector de URLs en el texto.
///
/// Detecta enlaces como:
/// - `https://ejemplo.com`
/// - `www.ejemplo.com`
/// - `ejemplo.com/pagina`
class UrlDetector implements LiveNoteDetector {
  const UrlDetector();

  // Patrón para detectar URLs
  static final _urlRegex = RegExp(
    r'(https?://)?(www\.)?[a-zA-Z0-9][-a-zA-Z0-9]*\.[a-zA-Z]{2,}(/\S*)?',
    caseSensitive: false,
  );

  @override
  bool shouldRun(String text) {
    return _urlRegex.hasMatch(text);
  }

  @override
  LiveNoteResult? detect(String text) {
    final matches = _urlRegex.allMatches(text);
    final urls = <String>{};

    for (final match in matches) {
      String url = match.group(0)!;
      // Remover puntuación al final (punto, coma, etc.)
      url = url.replaceAll(RegExp(r'[.,;:!?]+$'), '');
      if (url.endsWith('/')) url = url.substring(0, url.length - 1);
      urls.add(url);
    }

    if (urls.isEmpty) return null;

    final sorted = urls.toList();

    return LiveNoteResult(
      type: LiveNoteType.url,
      title: 'Enlace${sorted.length > 1 ? 's' : ''} detectado${sorted.length > 1 ? 's' : ''}',
      subtitle: sorted.length == 1 ? sorted.first : '${sorted.length} enlaces',
      icon: 0xe157, // Icons.link_rounded
      priority: 40,
      data: UrlResult(urls: sorted),
    );
  }
}
