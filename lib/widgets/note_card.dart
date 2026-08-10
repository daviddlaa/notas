import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/note.dart';

class NoteCard extends StatefulWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onTogglePin;
  final bool isHighlighted;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onLongPress,
    required this.onTogglePin,
    this.isHighlighted = false,
  });

  @override
  State<NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<NoteCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.90), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.90, end: 1.10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.10, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));
  }

  @override
  void didUpdateWidget(NoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.isPinned != widget.note.isPinned) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Formatea fechas de forma inteligente:
  /// - Hoy → "14:35"
  /// - Ayer → "Ayer"
  /// - Esta semana → "Mié", "Jue", etc.
  /// - Este año → "12 jul"
  /// - Anterior → "12 jul 2025"
  String _formatSmartDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 1) return 'Ahora';
      if (diff.inHours < 1) return '${diff.inMinutes}m';
      if (diff.inDays == 0) return DateFormat('HH:mm').format(date);
      if (diff.inDays == 1) return 'Ayer';
      if (diff.inDays < 7) {
        const days = ['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];
        return days[date.weekday % 7];
      }
      if (date.year == now.year) return DateFormat('d MMM').format(date);
      return DateFormat('d MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final note = widget.note;
    final title = note.title;
    final firstLetter = title.isNotEmpty ? title[0].toUpperCase() : '?';

    // Color determinístico a partir del título
    final hash = title.hashCode;
    final colorIndex = hash.abs() % 4;

    final bgColors = [
      colorScheme.primaryContainer,
      colorScheme.secondaryContainer,
      colorScheme.tertiaryContainer,
      colorScheme.surfaceContainerHighest,
    ];
    final fgColors = [
      colorScheme.onPrimaryContainer,
      colorScheme.onSecondaryContainer,
      colorScheme.onTertiaryContainer,
      colorScheme.onSurfaceVariant,
    ];

    final avatarBg = bgColors[colorIndex];
    final avatarFg = fgColors[colorIndex];

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        splashColor: colorScheme.primary.withValues(alpha: 0.08),
        highlightColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: widget.isHighlighted ? 0.85 : 1.0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // === Avatar ===
                    Tooltip(
                      message:
                          note.isPinned ? 'Desfijar nota' : 'Fijar nota',
                      child: AnimatedBuilder(
                        animation: _scaleAnimation,
                        builder: (context, child) => Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                        child: Ink(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: avatarBg,
                            shape: BoxShape.circle,
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: widget.onTogglePin,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // Primera letra
                                Center(
                                  child: Text(
                                    firstLetter,
                                    style: TextStyle(
                                      color: avatarFg,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                // Chinche superpuesta si está fijada
                                if (note.isPinned)
                                  Positioned(
                                    top: -4,
                                    right: -4,
                                    child: Text(
                                      '📌',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // === Contenido ===
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Título + Fecha
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatSmartDate(note.createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.outline,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          // Preview
                          if (note.content.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              note.content,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colorScheme.onSurfaceVariant,
                                height: 1.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Separador sutil alineado con el contenido
            Container(
              height: 0.5,
              margin: const EdgeInsets.only(left: 70),
              color: colorScheme.outlineVariant.withValues(alpha: 0.25),
            ),
          ],
        ),
      ),
    );
  }
}
