# Coinranking — 7Solutions Mobile Assignment

A Flutter app listing cryptocurrencies from the [Coinranking API](https://developers.coinranking.com/api/documentation):
paginated coin list, coin detail, search, and an invite item — built with `flutter_bloc`
and a feature-first layered architecture.

> Work in progress. The full README (architecture, task status, screenshots, decisions)
> lands in the final slice; see [docs/PLAN.md](docs/PLAN.md) and
> [docs/DECISIONS.md](docs/DECISIONS.md) in the meantime.

## Running

The API key is never committed. Supply your own Coinranking key at run time:

```bash
flutter pub get
flutter run --dart-define=COINRANKING_API_KEY=$COINRANKING_API_KEY
```

## Checks

```bash
flutter analyze   # must report zero issues
flutter test
```
