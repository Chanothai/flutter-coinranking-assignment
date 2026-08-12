import 'package:equatable/equatable.dart';

/// Everything that can happen to the detail sheet.
///
/// Neither event carries the uuid: the Bloc is created for exactly one coin and
/// closed with the sheet (ARCHITECTURE.md §3), so the coin it describes is a
/// property of the Bloc rather than of each event.
sealed class CoinDetailEvent extends Equatable {
  const CoinDetailEvent();

  @override
  List<Object?> get props => const [];
}

/// The sheet was opened: fetch `GET /v2/coin/:uuid`.
///
/// The list payload carries neither `description` nor `websiteUrl` (D8), so the
/// detail always costs one request.
final class CoinDetailRequested extends CoinDetailEvent {
  const CoinDetailRequested();
}

/// "Try again" was tapped inside the sheet: replay the request that failed.
final class CoinDetailRetried extends CoinDetailEvent {
  const CoinDetailRetried();
}
