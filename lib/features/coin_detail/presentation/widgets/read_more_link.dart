import 'package:flutter/material.dart';
import 'package:mobile_assignment/app/theme.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// The "Read more" link at the bottom of the detail sheet (task 2).
///
/// It takes a [Uri], never a raw string: validation happens in
/// `parseExternalUrl` *before* the link is built, so a coin whose `websiteUrl`
/// is missing, blank or not an `http(s)` URL renders no link at all rather than
/// a button that fails on tap (`security-baseline` M4).
class ReadMoreLink extends StatelessWidget {
  const ReadMoreLink({required this.url, super.key});

  /// An already-validated absolute `http`/`https` URL.
  final Uri url;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => _open(context),
      child: Padding(
        // Vertical only: the link sits flush with the description's left edge
        // in the design, but still needs a comfortable tap target.
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          AppLocalizations.of(context).readMore,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: kLinkColor,
            decoration: TextDecoration.underline,
            decorationColor: kLinkColor,
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    // Both are resolved before the await so nothing reads a BuildContext that
    // may have been unmounted while the browser was opening.
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).errorCouldNotOpenLink;

    var launched = false;
    try {
      // External, never an in-app web view: the user leaves for their browser
      // and comes back to the sheet exactly as they left it.
      launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Exception {
      // A device with no browser, or a platform channel that refused.
      launched = false;
    }

    if (!launched) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
