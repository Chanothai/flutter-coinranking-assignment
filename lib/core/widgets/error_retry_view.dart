import 'package:flutter/material.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// The error state required by task 3: one explanatory line and a button that
/// re-runs the request that failed (design `03-3.png`).
///
/// Sized to its content rather than to the screen, so the same widget serves
/// both placements: centred as a full-screen state, or appended under a list
/// that already has rows when only the *next* page failed.
class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({
    required this.message,
    required this.onRetry,
    super.key,
  });

  /// Already-localized sentence; the caller resolves it from a `Failure` so
  /// this widget stays free of the error taxonomy.
  final String message;

  /// Re-dispatches the failed event to the Bloc.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}
