import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/l10n/app_localizations.dart';

/// Turns a [Failure] into the sentence shown above the "Try again" button.
///
/// Blocs never carry prose (ARCHITECTURE.md §5): they put a typed [Failure] in
/// state and the presentation layer picks the wording. The `switch` is
/// exhaustive over the sealed taxonomy, so adding a failure type breaks the
/// build here rather than silently falling through to a generic message.
///
/// A rate-limited or key-less request gets its own message on purpose (D4/D12):
/// a reviewer who forgot `--dart-define` is told exactly that, instead of
/// "Something went wrong".
String failureMessage(AppLocalizations l10n, Failure failure) {
  return switch (failure) {
    NetworkFailure() => l10n.errorNoConnection,
    RateLimitFailure() => l10n.errorRateLimited,
    ServerFailure() => l10n.errorServer,
    ClientFailure() => l10n.errorApiKey,
    ParsingFailure() => l10n.errorUnexpectedResponse,
    UnknownFailure() => l10n.errorGenericTitle,
  };
}
