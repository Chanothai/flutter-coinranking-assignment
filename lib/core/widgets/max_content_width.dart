import 'package:flutter/material.dart';

/// Widest the app's content is allowed to get, in logical pixels.
///
/// A coin row stretched across a landscape tablet leaves the price marooned a
/// hand's width from its symbol; capping the column keeps the line length
/// readable on every screen the app is graded on (`project-gotchas` #9).
const double kMaxContentWidth = 640;

/// Centres [child] and stops it growing past [kMaxContentWidth].
///
/// A no-op on phones, where the available width is always smaller.
class MaxContentWidth extends StatelessWidget {
  const MaxContentWidth({
    required this.child,
    this.maxWidth = kMaxContentWidth,
    super.key,
  });

  final Widget child;

  /// Overridable so the detail sheet can use a narrower column.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
