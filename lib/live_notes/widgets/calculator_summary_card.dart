import 'package:flutter/material.dart';

import '../models/live_note_result.dart';
import '../models/calculator_result.dart';

/// Tarjeta compacta para resultados de tipo [LiveNoteType.calculator].
class CalculatorSummaryCard extends StatelessWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const CalculatorSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final calc = result.data as CalculatorResult?;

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
              Icons.calculate_outlined,
              size: 14,
              color: colorScheme.onTertiaryContainer.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Text(
              calc?.formattedResult ?? result.title,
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
