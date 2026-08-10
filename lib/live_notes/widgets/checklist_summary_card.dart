import 'package:flutter/material.dart';

import '../models/live_note_result.dart';
import '../models/checklist_result.dart';

/// Tarjeta compacta para resultados de tipo [LiveNoteType.checklist].
class ChecklistSummaryCard extends StatelessWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const ChecklistSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final checklist = result.data as ChecklistResult?;
    final completed = checklist?.completedCount ?? 0;
    final total = checklist?.totalCount ?? 0;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      color: colorScheme.secondaryContainer,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              completed == total && total > 0
                  ? Icons.task_alt_rounded
                  : Icons.checklist_rounded,
              size: 14,
              color: colorScheme.onSecondaryContainer.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Text(
              total > 0 ? '$completed/$total' : result.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
