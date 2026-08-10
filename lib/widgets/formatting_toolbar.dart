import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─── FormattingToolbar ─── Barra contextual sobre el teclado ──────────────

/// Barra compacta de formato que aparece sobre el teclado en el editor.
///
/// Proporciona botones para aplicar sintaxis Markdown:
/// - **Negrita** (`**texto**`)
/// - *Itálica* (`*texto*`)
/// - Lista con viñetas (`- texto`)
/// - Lista numerada (`1. texto`)
/// - Encabezado (`# texto`)
class FormattingToolbar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ColorScheme colorScheme;

  const FormattingToolbar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ToolbarButton(
            icon: Icons.format_bold,
            tooltip: 'Negrita',
            onPressed: () => _applyFormat(_toggleBold),
            iconSize: 20,
            colorScheme: colorScheme,
          ),
          _ToolbarButton(
            icon: Icons.format_italic,
            tooltip: 'Itálica',
            onPressed: () => _applyFormat(_toggleItalic),
            iconSize: 20,
            colorScheme: colorScheme,
          ),
          _ToolbarDivider(colorScheme: colorScheme),
          _ToolbarButton(
            icon: Icons.format_list_bulleted,
            tooltip: 'Lista',
            onPressed: () => _applyFormat(_toggleBulletList),
            iconSize: 20,
            colorScheme: colorScheme,
          ),
          _ToolbarButton(
            icon: Icons.format_list_numbered,
            tooltip: 'Lista numerada',
            onPressed: () => _applyFormat(_toggleNumberedList),
            iconSize: 20,
            colorScheme: colorScheme,
          ),
          _ToolbarDivider(colorScheme: colorScheme),
          _ToolbarButton(
            icon: Icons.title,
            tooltip: 'Encabezado',
            onPressed: () => _applyFormat(_toggleHeading),
            iconSize: 20,
            colorScheme: colorScheme,
          ),
        ],
      ),
    );
  }

  /// Aplica el formato y da retroalimentación háptica + re-enfoque.
  void _applyFormat(VoidCallback formatAction) {
    HapticFeedback.lightImpact();
    formatAction();
    // Re-enfocar el TextField después de aplicar formato
    focusNode.requestFocus();
  }

  // ── Bold: envuelve selección con `**` ──

  void _toggleBold() {
    _wrapSelection('**', '**');
  }

  // ── Italic: envuelve selección con `*` ──

  void _toggleItalic() {
    _wrapSelection('*', '*');
  }

  // ── Bullet List: añade/remueve `- ` al inicio de línea ──

  void _toggleBulletList() {
    _toggleLinePrefix('- ');
  }

  // ── Numbered List: añade/remueve `1. ` al inicio de línea ──

  void _toggleNumberedList() {
    _toggleLinePrefix('1. ');
  }

  // ── Heading: añade/remueve `# ` al inicio de línea ──

  void _toggleHeading() {
    _toggleLinePrefix('# ');
  }

  // ── Wrapper genérico para selección ──

  void _wrapSelection(String prefix, String suffix) {
    final text = controller.text;
    final sel = controller.selection;
    if (!sel.isValid) return;

    if (sel.start < sel.end) {
      // Hay texto seleccionado → toggle wrap/unwrap
      final selected = text.substring(sel.start, sel.end);
      final isFormatted =
          selected.startsWith(prefix) && selected.endsWith(suffix);

      if (isFormatted && selected.length >= prefix.length + suffix.length) {
        // Unwrap
        final unwrapped = selected.substring(
          prefix.length,
          selected.length - suffix.length,
        );
        controller.text = text.replaceRange(sel.start, sel.end, unwrapped);
        controller.selection = TextSelection(
          baseOffset: sel.start,
          extentOffset: sel.start + unwrapped.length,
        );
      } else {
        // Wrap
        final wrapped = '$prefix$selected$suffix';
        controller.text = text.replaceRange(sel.start, sel.end, wrapped);
        controller.selection = TextSelection(
          baseOffset: sel.start + prefix.length,
          extentOffset: sel.start + prefix.length + selected.length,
        );
      }
    } else {
      // Sin selección → insertar marcadores con cursor enmedio
      final pos = sel.baseOffset;
      controller.text = text.replaceRange(pos, pos, '$prefix$suffix');
      controller.selection = TextSelection.collapsed(offset: pos + prefix.length);
    }
  }

  // ── Prefix toggle para línea actual ──

  void _toggleLinePrefix(String prefix) {
    final text = controller.text;
    final sel = controller.selection;
    if (!sel.isValid) return;

    final pos = sel.baseOffset;

    // Encontrar inicio y fin de la línea actual
    int lineStart = pos;
    while (lineStart > 0 && text[lineStart - 1] != '\n') {
      lineStart--;
    }

    int lineEnd = pos;
    while (lineEnd < text.length && text[lineEnd] != '\n') {
      lineEnd++;
    }

    final line = text.substring(lineStart, lineEnd);
    final hasPrefix = line.startsWith(prefix);

    if (hasPrefix) {
      // Remover prefijo
      controller.text = text.replaceRange(lineStart, lineEnd, line.substring(prefix.length));
      final newPos = (pos - prefix.length).clamp(0, controller.text.length);
      controller.selection = TextSelection.collapsed(offset: newPos);
    } else {
      // Añadir prefijo
      controller.text = text.replaceRange(lineStart, lineStart, prefix);
      controller.selection = TextSelection.collapsed(offset: pos + prefix.length);
    }
  }
}

// ─── _ToolbarButton ─── Botón individual con efecto scale ─────────────────

class _ToolbarButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double iconSize;
  final ColorScheme colorScheme;

  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.iconSize,
    required this.colorScheme,
  });

  @override
  State<_ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<_ToolbarButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.88), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.88, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _scaleCtrl,
      curve: Curves.easeOutBack,
    ));
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  void _handlePress() {
    _scaleCtrl.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnim.value,
        child: child,
      ),
      child: Tooltip(
        message: widget.tooltip,
        child: InkWell(
          onTap: _handlePress,
          splashColor: widget.colorScheme.primary.withValues(alpha: 0.1),
          highlightColor: widget.colorScheme.primary.withValues(alpha: 0.05),
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: widget.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── _ToolbarDivider ─── Separador vertical sutil ─────────────────────────

class _ToolbarDivider extends StatelessWidget {
  final ColorScheme colorScheme;

  const _ToolbarDivider({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: colorScheme.outlineVariant.withValues(alpha: 0.25),
    );
  }
}
