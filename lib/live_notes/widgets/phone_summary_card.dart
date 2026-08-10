import 'package:flutter/material.dart';

import '../models/live_note_result.dart';
import '../models/phone_result.dart';

/// Tarjeta compacta para resultados de tipo [LiveNoteType.phone].
class PhoneSummaryCard extends StatelessWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const PhoneSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final phoneResult = result.data as PhoneResult?;
    final firstPhone = phoneResult?.phoneNumbers.isNotEmpty == true ? phoneResult!.phoneNumbers.first : null;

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
              Icons.phone_rounded,
              size: 14,
              color: colorScheme.onSecondaryContainer.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Text(
              firstPhone ?? result.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
