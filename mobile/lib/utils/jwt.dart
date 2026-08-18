import 'dart:convert';

/// Minimal, *unverified* JWT payload reader.
///
/// The signature is validated server-side on every request; the app only peeks
/// at the claims to decide what to render. Never make a security decision on
/// the strength of this alone.
abstract final class Jwt {
  static Map<String, dynamic> decodePayload(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return const {};

    try {
      final normalised = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalised));
      final payload = jsonDecode(decoded);
      return payload is Map<String, dynamic> ? payload : const {};
    } on FormatException {
      return const {};
    }
  }

  /// Reads the backend's `roles` claim (a JSON array of authority strings).
  static List<String> rolesOf(String token) {
    final claim = decodePayload(token)['roles'];
    return switch (claim) {
      final List<dynamic> list => list.whereType<String>().toList(),
      final String single => [single],
      _ => const [],
    };
  }
}
