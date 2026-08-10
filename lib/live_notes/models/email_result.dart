import 'detector_result.dart';

/// Resultado del detector de emails.
class EmailResult extends DetectorResult {
  final List<String> emails;

  const EmailResult({required this.emails});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EmailResult && _listEquals(other.emails, emails);
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(emails);
}
