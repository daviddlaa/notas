import 'detector_result.dart';

/// Resultado del detector de teléfonos.
class PhoneResult extends DetectorResult {
  final List<String> phoneNumbers;

  const PhoneResult({required this.phoneNumbers});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PhoneResult && _listEquals(other.phoneNumbers, phoneNumbers);
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(phoneNumbers);
}
