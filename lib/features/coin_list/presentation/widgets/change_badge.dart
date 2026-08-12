import 'package:flutter/material.dart';
import 'package:mobile_assignment/app/theme.dart';
import 'package:mobile_assignment/core/utils/change_formatter.dart';

/// The 24h change indicator (D6).
///
/// Task 1 asks for "a red down arrow / green up arrow" while the designs show a
/// coloured pill with a signed percentage; this satisfies both by putting the
/// arrow inside the pill. Zero counts as up — the spec says red when negative,
/// green otherwise. A null change is a neutral pill with an em dash and no
/// arrow, because "the API did not say" is not the same as "flat".
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({required this.change, super.key});

  /// Percentage change over 24h; null when the API omitted it (gotcha #2).
  final double? change;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatted = formatChange(change);

    final (
      Color background,
      Color foreground,
      IconData? arrow,
    ) = switch (formatted.direction) {
      ChangeDirection.up => (
        kChangeUpColor,
        kChangeOnColor,
        Icons.arrow_upward_rounded,
      ),
      ChangeDirection.down => (
        kChangeDownColor,
        kChangeOnColor,
        Icons.arrow_downward_rounded,
      ),
      ChangeDirection.none => (
        theme.colorScheme.surfaceContainerHighest,
        theme.colorScheme.onSurfaceVariant,
        null,
      ),
    };

    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      color: foreground,
      fontWeight: FontWeight.w600,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (arrow != null) ...[
              Icon(
                arrow,
                size: (labelStyle?.fontSize ?? 12) * 1.1,
                color: foreground,
              ),
              const SizedBox(width: 1),
            ],
            Text(formatted.label, style: labelStyle),
          ],
        ),
      ),
    );
  }
}
