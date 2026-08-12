import 'package:flutter/material.dart';
import 'package:mobile_assignment/app/theme.dart';
import 'package:mobile_assignment/core/widgets/coin_icon.dart';
import 'package:mobile_assignment/features/coin_list/presentation/widgets/coin_row.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// The page the invite shares (task 7). Exactly this URL, nothing appended.
const String kInviteShareUrl = 'https://www.7solutions.co.th/jobs';

/// The "Invite Friends" row the list injects at rows 5, 10, 20, 40, 80 and 160
/// (task 7, design `07-1.png`).
///
/// It renders wherever `composeListItems` put it and knows nothing about
/// positions — where it belongs is the pure function's business (D2), what it
/// looks like and what it shares is this widget's.
class InviteRow extends StatelessWidget {
  const InviteRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final accent = theme.colorScheme.primary;

    return Material(
      // Tinted, so the row reads as an advert and not as a coin the user could
      // have missed while scrolling.
      color: kInviteBackgroundColor,
      child: InkWell(
        onTap: () => _share(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CoinRow.horizontalPadding,
            vertical: 14,
          ),
          child: Row(
            children: [
              // Sized like a coin icon so the title lines up with the symbols
              // above and below it rather than starting somewhere new.
              SizedBox.square(
                dimension: kCoinIconSize,
                child: Icon(
                  Icons.person_add_alt_1,
                  color: accent,
                  size: kCoinIconSize * 0.7,
                ),
              ),
              const SizedBox(width: CoinRow.gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.inviteTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.inviteSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(color: accent),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the platform share sheet with the jobs page (task 7).
  Future<void> _share(BuildContext context) async {
    // Resolved before the await: on an iPad the sheet is a popover that has to
    // be anchored to the row the user tapped, or it points at the middle of the
    // screen. The rect is in global coordinates, which is what share_plus
    // expects.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    await SharePlus.instance.share(
      ShareParams(
        // A Uri rather than text: iOS then renders the site's title and icon in
        // the sheet instead of a bare string.
        uri: Uri.parse(kInviteShareUrl),
        sharePositionOrigin: origin,
      ),
    );
  }
}
