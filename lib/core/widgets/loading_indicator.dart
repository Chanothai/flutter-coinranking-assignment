import 'package:flutter/material.dart';

/// Full-screen spinner shown while the **first** page is loading (task 3,
/// design `03-1.png`). Deliberately the default Material size so it reads as
/// "the screen is busy".
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

/// Spinner shown at the bottom of an already-populated list while the **next**
/// page loads (task 3, design `03-2.png`).
///
/// Half the diameter and a thinner stroke than [LoadingIndicator] so the two
/// states are never confused with each other.
class BottomLoadingIndicator extends StatelessWidget {
  const BottomLoadingIndicator({super.key});

  /// Diameter of the inline spinner, in logical pixels.
  static const double _diameter = 20;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox.square(
          dimension: _diameter,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
