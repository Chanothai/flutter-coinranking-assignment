import 'package:equatable/equatable.dart';

/// Typed error taxonomy shared by the whole app (DECISIONS.md D4).
///
/// Repositories throw these instead of returning a wrapper type (D10); Blocs
/// catch them and place them in state. Wording lives in the presentation layer:
/// a `Failure` never carries user-facing prose.
sealed class Failure extends Equatable implements Exception {
  const Failure();

  @override
  List<Object?> get props => const [];

  @override
  bool get stringify => true;
}

/// No usable connection: connect/receive timeout or the socket never opened.
final class NetworkFailure extends Failure {
  const NetworkFailure();
}

/// HTTP 429 — the Coinranking free tier throttles aggressively, and a request
/// sent without an API key is throttled almost immediately.
final class RateLimitFailure extends Failure {
  const RateLimitFailure();
}

/// HTTP 5xx, or HTTP 200 whose envelope reports `status != "success"`.
final class ServerFailure extends Failure {
  const ServerFailure();
}

/// HTTP 4xx other than 429, and the fail-fast case of a missing API key
/// (401/403 both mean "the key is missing or invalid").
final class ClientFailure extends Failure {
  const ClientFailure();
}

/// The response was not the shape the API documents (wrong types, missing
/// envelope), or decoding threw.
final class ParsingFailure extends Failure {
  const ParsingFailure();
}

/// Anything the mapper cannot attribute to one of the cases above.
final class UnknownFailure extends Failure {
  const UnknownFailure();
}
