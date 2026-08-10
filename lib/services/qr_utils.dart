import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/note.dart';

/// Resultado de decodificar un QR de nota
class QrNoteData {
  final String title;
  final String content;
  final String contentHash;
  final String? sourceUserId;

  const QrNoteData({
    required this.title,
    required this.content,
    required this.contentHash,
    this.sourceUserId,
  });
}

class QrUtils {
  static const int _version = 1;

  /// Límite de caracteres para el texto codificado en QR (~2KB para QR versión 25)
  static const int maxEncodedLength = 1700;

  /// Computa hash SHA-256 del contenido de una nota.
  /// El hash es determinístico: mismo contenido = mismo hash siempre.
  static String computeHash(String content) {
    return sha256.convert(utf8.encode(content)).toString();
  }

  /// Codifica una nota en formato JSON compacto para generar un QR.
  /// Incluye el hash del contenido y opcionalmente el userId del remitente.
  /// Formato: {"v":1,"t":"título","c":"contenido","h":"hash","u":"userId"}
  static String encodeNote(Note note, {String? userId}) {
    final data = <String, dynamic>{
      'v': _version,
      't': note.title,
      'c': note.content,
      'h': computeHash(note.content),
    };
    if (userId != null) {
      data['u'] = userId;
    }
    return jsonEncode(data);
  }

  /// Decodifica el texto de un QR y devuelve los datos de la nota.
  /// Retorna null si el formato es inválido.
  static QrNoteData? decodeNote(String qrData) {
    try {
      final data = jsonDecode(qrData) as Map<String, dynamic>;
      final version = data['v'] as int?;
      if (version == null || version != _version) return null;

      final title = data['t'] as String? ?? '';
      final content = data['c'] as String? ?? '';
      final hash = data['h'] as String? ?? computeHash(content);
      final userId = data['u'] as String?;

      if (title.isEmpty && content.isEmpty) return null;

      return QrNoteData(
        title: title,
        content: content,
        contentHash: hash,
        sourceUserId: userId,
      );
    } catch (e) {
      return null;
    }
  }

  /// Verifica si una nota es demasiado larga para codificarla en QR.
  static bool isTooLong(Note note) {
    return encodeNote(note).length > maxEncodedLength;
  }

  /// Obtiene la longitud del texto codificado para una nota.
  static int getEncodedLength(Note note) {
    return encodeNote(note).length;
  }
}
