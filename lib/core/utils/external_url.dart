/// Validates a URL that came from the API before it is handed to the OS.
///
/// The coin's `websiteUrl` is the only string in this app that leaves it
/// through `url_launcher`, so it is the one place where an attacker-controlled
/// payload could ask the device to open something other than a web page —
/// `tel:`, `sms:`, an app deep link, or a `file:` path
/// (`security-baseline` M4). Returning a [Uri] only for absolute `http`/`https`
/// URLs lets the caller decide *not to render the link at all*, which is
/// stricter than validating at tap time.
///
/// Returns null for null, blank, unparseable, scheme-less and non-web input.
Uri? parseExternalUrl(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;

  // A relative URL ("bitcoin.org") has no scheme and no host; launching it
  // would be resolved against nothing.
  if (!uri.hasScheme || uri.host.isEmpty) return null;

  return switch (uri.scheme.toLowerCase()) {
    'http' || 'https' => uri,
    _ => null,
  };
}
