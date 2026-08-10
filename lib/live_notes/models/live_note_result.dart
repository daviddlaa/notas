import 'detector_result.dart';

/// Tipos de resultados soportados por el Live Notes Engine.
///
/// Cada detector registrado se identifica mediante un valor de este enum.
/// Usar el enum en lugar de Strings:
/// - Previene errores tipográficos (typos).
/// - Permite al compilador verificar que todos los casos se manejan.
/// - Facilita refactors y renames.
enum LiveNoteType {
  /// Lista de compras con precios.
  shopping,

  /// Expresiones matemáticas.
  calculator,

  /// Listas de tareas ([ ] / [x]).
  checklist,

  /// Recordatorios con fecha.
  reminder,

  /// Información de contacto.
  contact,

  /// URLs detectadas.
  url,

  /// Números de teléfono.
  phone,

  /// Direcciones de email.
  email,

  /// Texto extraído de imágenes.
  ocr,

  /// Contenido de documentos PDF.
  pdf,

  /// Análisis con inteligencia artificial.
  ai,

  /// Listas numeradas (1., 2., a), b), I., II.).
  numberedList,
}

/// Resultado base de un detector de Live Notes.
///
/// Cada detector produce una instancia de [LiveNoteResult] con información
/// estructurada sobre lo que detectó en el texto.
///
/// ## Type-safety
///
/// [data] ahora es de tipo [DetectorResult]? en lugar de `dynamic`,
/// garantizando que no haya cast inseguros en la UI.
/// Ver [ShoppingResult] como ejemplo de implementación.
class LiveNoteResult {
  /// Tipo de resultado (ej: [LiveNoteType.shopping]).
  final LiveNoteType type;

  /// Título descriptivo para mostrar en la UI (ej: "Compras detectadas").
  final String title;

  /// Subtítulo con resumen (ej: "3 productos").
  final String subtitle;

  /// Datos específicos del detector tipados como [DetectorResult].
  ///
  /// NUNCA usar `dynamic` o `Object?` aquí. Cada detector concreto
  /// producirá su propio subtipo de [DetectorResult].
  final DetectorResult? data;

  /// Prioridad de visualización (menor número = mayor prioridad).
  final int priority;

  /// Icono representativo (código de icono Material, ej: Icons.shopping_bag).
  final int icon;

  const LiveNoteResult({
    required this.type,
    required this.title,
    required this.subtitle,
    this.data,
    this.priority = 0,
    required this.icon,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LiveNoteResult &&
        other.type == type &&
        other.title == title &&
        other.subtitle == subtitle &&
        other.priority == priority &&
        other.icon == icon &&
        other.data == data;
  }

  @override
  int get hashCode => Object.hash(type, title, subtitle, priority, icon, data.hashCode);
}
