import 'package:flutter/material.dart';

/// A centred one-line message for a request that succeeded and returned
/// nothing (design `05-2.png`).
///
/// Deliberately not the error view: an empty result is not a failure, so it
/// offers no "Try again" — retrying the same query would return the same
/// nothing. The user's next move is to type something else (D3).
class EmptyView extends StatelessWidget {
  const EmptyView({required this.message, super.key});

  /// Already-localized sentence.
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
