import 'package:flutter/material.dart';

import '../models/live_note_result.dart';

/// Tarjeta compacta para resultados de tipo [LiveNoteType.pdf].
class PdfSummaryCard extends StatelessWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const PdfSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      color: colorScheme.errorContainer,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.picture_as_pdf_rounded,
              size: 14,
              color: colorScheme.onErrorContainer.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Text(
              result.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colorScheme.onErrorContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
