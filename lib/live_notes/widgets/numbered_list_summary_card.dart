import 'package:flutter/material.dart';

import '../models/live_note_result.dart';
import '../models/numbered_list_result.dart';

/// Tarjeta compacta para resultados de tipo [LiveNoteType.numberedList].
class NumberedListSummaryCard extends StatelessWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const NumberedListSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final numbered = result.data as NumberedListResult?;
    final total = numbered?.totalCount ?? 0;
    final completed = numbered?.completedCount ?? 0;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      color: colorScheme.tertiaryContainer,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.format_list_numbered_rounded,
              size: 14,
              color: colorScheme.onTertiaryContainer.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Text(
              total > 0 ? '$total items · $completed/$total' : result.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onTertiaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
