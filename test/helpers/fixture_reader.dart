import 'dart:convert';
import 'dart:io';

/// Loads a captured Coinranking response from `test/fixtures/coinranking/`.
///
/// Tests assert against real payloads instead of hand-written JSON literals, so
/// that string-typed numbers and null fields are exercised exactly as the API
/// sends them (see `project-gotchas` #2).
String fixture(String fileName) =>
    File('test/fixtures/coinranking/$fileName').readAsStringSync();

/// Same as [fixture], decoded into the JSON object the API returned.
Map<String, dynamic> fixtureJson(String fileName) =>
    json.decode(fixture(fileName)) as Map<String, dynamic>;
