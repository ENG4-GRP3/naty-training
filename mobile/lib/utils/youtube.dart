/// Reading the video out of a YouTube link, by the same rule as the server's
/// `YoutubeLinks` (`server/.../services/YoutubeLinks.java`): the quiz form
/// uses it to catch a bad link before saving. Change both together.
///
/// Accepted: `youtu.be/<id>`, and on `youtube.com` or `youtube-nocookie.com`
/// (with or without `www.`, `m.` or `music.`): `/watch?v=<id>`,
/// `/embed/<id>`, `/shorts/<id>`, `/live/<id>` and `/v/<id>`. The scheme may be
/// left out. Other query parameters (`t`, `list`, ...) are ignored.
library;

/// Longer input is rejected rather than parsed.
const int youtubeLinkMaxLength = 300;

final RegExp _videoId = RegExp(r'^[A-Za-z0-9_-]{11}$');
final RegExp _scheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://');

const _idPaths = {'embed', 'shorts', 'live', 'v'};

/// The 11-character video id of [link], or null when it isn't a YouTube
/// video link.
String? youtubeVideoId(String? link) {
  if (link == null) return null;
  var trimmed = link.trim();
  if (trimmed.isEmpty || trimmed.length > youtubeLinkMaxLength) return null;
  if (!_scheme.hasMatch(trimmed)) trimmed = 'https://$trimmed';

  final Uri uri;
  try {
    uri = Uri.parse(trimmed);
  } on FormatException {
    return null;
  }
  final scheme = uri.scheme.toLowerCase();
  if ((scheme != 'http' && scheme != 'https') || uri.host.isEmpty) {
    return null;
  }

  final host = _stripSubdomain(uri.host.toLowerCase());
  final segments = [
    for (final segment in uri.path.split('/'))
      if (segment.isNotEmpty) segment,
  ];

  String? candidate;
  if (host == 'youtu.be') {
    candidate = segments.isEmpty ? null : segments.first;
  } else if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
    if (segments.length == 1 && segments.first == 'watch') {
      candidate = _rawQueryParameter(uri.query, 'v');
    } else if (segments.length >= 2 && _idPaths.contains(segments.first)) {
      candidate = segments[1];
    }
  }
  return candidate != null && _videoId.hasMatch(candidate) ? candidate : null;
}

/// `https://www.youtube.com/watch?v=<id>` for [link], or null when it isn't
/// one. The form the server stores.
String? youtubeCanonicalUrl(String? link) {
  final id = youtubeVideoId(link);
  return id == null ? null : youtubeWatchUrl(id);
}

/// The page of the video [videoId] on YouTube.
String youtubeWatchUrl(String videoId) =>
    'https://www.youtube.com/watch?v=$videoId';

String _stripSubdomain(String host) {
  for (final prefix in const ['www.', 'm.', 'music.']) {
    if (host.startsWith(prefix)) return host.substring(prefix.length);
  }
  return host;
}

/// The still-encoded value of [name] in [query], as the server reads it, so
/// an escaped id is refused on both sides.
String? _rawQueryParameter(String query, String name) {
  for (final pair in query.split('&')) {
    final equals = pair.indexOf('=');
    if (equals > 0 && pair.substring(0, equals) == name) {
      return pair.substring(equals + 1);
    }
  }
  return null;
}
