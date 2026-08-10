import 'package:flutter/material.dart';

import '../models/live_note_result.dart';
import '../models/reminder_result.dart';

/// Tarjeta compacta para resultados de tipo [LiveNoteType.reminder].
class ReminderSummaryCard extends StatelessWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const ReminderSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final reminder = result.data as ReminderResult?;
    final firstItem = reminder?.items.isNotEmpty == true ? reminder!.items.first : null;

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
              Icons.notifications_outlined,
              size: 14,
              color: colorScheme.onErrorContainer.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                firstItem?.formattedDate ?? result.title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onErrorContainer,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
