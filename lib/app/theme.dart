import 'package:flutter/material.dart';

/// Seed colour for the app's Material 3 scheme.
///
/// Sampled from the assignment designs: the surface in `01-1.png`/`03-3.png` is
/// `#FEF7FF` and the "Try again" label is `#6750A4`, which is the Material 3
/// baseline scheme generated from this seed. Matching it is the cheapest way to
/// satisfy the "UI aligns closely with the given design" criterion.
const _seedColor = Color(0xFF6750A4);

/// Background of the pill shown for a non-negative 24h change (D6).
///
/// Sampled from design `01-1.png` (`#66BB6A`). It is a semantic status colour
/// rather than a brand colour, so it is deliberately outside the generated
/// [ColorScheme] — tinting it with the seed would make "up" read as "primary".
const Color kChangeUpColor = Color(0xFF66BB6A);

/// Background of the pill shown for a negative 24h change (`#EF5350` in
/// design `01-1.png`).
const Color kChangeDownColor = Color(0xFFEF5350);

/// Foreground used on both change pills; both backgrounds are dark enough for
/// white text at the pill's font size.
const Color kChangeOnColor = Color(0xFFFFFFFF);

/// Background of the "Invite Friends" row (task 7).
///
/// Sampled from design `07-1.png` (`#EDE7F6`), a lavender tint the generated
/// scheme has no exact token for: `secondaryContainer` (`#E8DEF8`) is more
/// saturated and `surfaceContainerHighest` (`#E6E0E9`) is greyer. The row's
/// whole job is to look unlike a coin row, so the design's own tint wins.
const Color kInviteBackgroundColor = Color(0xFFEDE7F6);

/// Colour of the "Read more" link on the detail sheet.
///
/// Sampled from design `02-1.png` (`#1D9AF3`). Deliberately outside the
/// generated [ColorScheme]: the design's link is web-link blue, while the
/// scheme's `primary` is the app's purple, and a link that matches the brand
/// stops reading as a link.
const Color kLinkColor = Color(0xFF1D9AF3);

/// The single light theme used by the app.
ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(seedColor: _seedColor);
  return ThemeData(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      centerTitle: false,
    ),
    // The detail sheet's drag handle is wider in design `02-1.png` than
    // Material's 32×4 default; its background (`#F7F2FA`) already matches
    // `surfaceContainerLow`, which is what a Material 3 sheet uses.
    bottomSheetTheme: const BottomSheetThemeData(
      dragHandleSize: Size(48, 4),
    ),
  );
}
