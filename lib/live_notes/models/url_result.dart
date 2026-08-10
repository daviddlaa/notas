import 'detector_result.dart';

/// Resultado del detector de URLs.
class UrlResult extends DetectorResult {
  final List<String> urls;

  const UrlResult({required this.urls});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UrlResult && _listEquals(other.urls, urls);
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(urls);
}
