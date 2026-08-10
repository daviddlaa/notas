import 'package:flutter/material.dart';

import '../models/checklist_result.dart';

/// Widget que renderiza una lista de items con checkboxes táctiles.
///
/// Cada item muestra un [Checkbox] con estilo armonizado al tema de la app,
/// seguido del texto descriptivo. Al tocar el checkbox o el texto, se
/// ejecuta [onToggle] con el índice del item.
///
/// ## Uso
///
/// - **Reader**: Reemplaza la línea de texto plano por un [InteractiveChecklistRow].
/// - **Editor**: Muestra la lista completa debajo de los Live Widgets.
///
/// ## Estilo
///
/// Usa [colorScheme.primary] para el checkbox activo y [colorScheme.secondaryContainer]
/// como fondo sutil, manteniendo la armonía visual de la app.
class InteractiveChecklist extends StatelessWidget {
  /// Items del checklist a mostrar.
  final List<ChecklistItem> items;

  /// Esquema de colores del tema actual.
  final ColorScheme colorScheme;

  /// Callback cuando se togglea un item. Recibe el índice del item.
  final void Function(int index)? onToggle;

  /// Si es `true`, muestra separadores entre items.
  final bool showDividers;

  /// Tamaño de fuente para el texto de los items.
  final double fontSize;

  const InteractiveChecklist({
    super.key,
    required this.items,
    required this.colorScheme,
    this.onToggle,
    this.showDividers = false,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(items.length * 2 - 1, (i) {
        // Los índices pares son items, los impares son separadores
        if (i.isOdd) {
          if (showDividers) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Divider(
                height: 1,
                thickness: 0.5,
                color: colorScheme.outlineVariant.withValues(alpha: 0.2),
              ),
            );
          }
          return const SizedBox(height: 4);
        }
        return _buildItem(i ~/ 2);
      }),
    );
  }

  Widget _buildItem(int index) {
    final item = items[index];
    final isChecked = item.isChecked;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Checkbox táctil con estilo armonizado
          SizedBox(
            width: 28,
            height: 28,
            child: Transform.scale(
              scale: 0.85,
              child: Checkbox(
                value: isChecked,
                onChanged: onToggle != null ? (_) => onToggle!(index) : null,
                activeColor: colorScheme.primary,
                checkColor: colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                side: BorderSide(
                  color: isChecked
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Texto del item (táctil también)
          Expanded(
            child: GestureDetector(
              onTap: onToggle != null ? () => onToggle!(index) : null,
              child: Text(
                item.name,
                style: TextStyle(
                  fontSize: fontSize,
                  height: 1.4,
                  decoration: isChecked
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor: colorScheme.onSurface.withValues(alpha: 0.4),
                  color: isChecked
                      ? colorScheme.onSurface.withValues(alpha: 0.45)
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Parsea una línea de texto para determinar si es un item de checklist
/// y devuelve su nombre y estado, o null si no es un item de checklist.
///
/// Soporta formatos:
/// - `[ ] nombre`, `[x] nombre`, `- [ ] nombre`
/// - `☐ nombre`, `☑ nombre`
/// - `- nombre`, `• nombre`
/// - Texto plano sin marcador (asumido pendiente)
(ChecklistItem? parsedItem, String rawLine) parseChecklistLine(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return (null, line);

  // [x] nombre o [ ] nombre
  final bracketMatch = RegExp(r'^-?\s*\[\s*(x|X| )\s*\]\s*(.+)$')
      .firstMatch(trimmed);
  if (bracketMatch != null) {
    final isChecked = bracketMatch.group(1)!.toLowerCase() == 'x';
    final name = bracketMatch.group(2)!.trim();
    if (name.isNotEmpty) {
      return (ChecklistItem(name: name, isChecked: isChecked), line);
    }
  }

  // ☑ nombre o ☐ nombre
  final symbolMatch = RegExp(r'^[☑☐]\s*(.+)$').firstMatch(trimmed);
  if (symbolMatch != null) {
    final isChecked = trimmed.startsWith('☑');
    final name = symbolMatch.group(1)!.trim();
    if (name.isNotEmpty) {
      return (ChecklistItem(name: name, isChecked: isChecked), line);
    }
  }

  // - nombre o • nombre
  final dashMatch = RegExp(r'^[-•]\s+(.+)$').firstMatch(trimmed);
  if (dashMatch != null) {
    final name = dashMatch.group(1)!.trim();
    if (name.isNotEmpty) {
      return (ChecklistItem(name: name, isChecked: false), line);
    }
  }

  return (null, line);
}
