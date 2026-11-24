package com.naty.training.services;

import java.net.URI;
import java.net.URISyntaxException;
import java.util.Arrays;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * Reads the video out of a YouTube link. The mobile app applies the same rule
 * ({@code lib/utils/youtube.dart}) so the quiz form catches a bad link before saving;
 * change both together.
 *
 * <p>Accepted: {@code youtu.be/<id>}, and on {@code youtube.com} or
 * {@code youtube-nocookie.com} (with or without {@code www.}, {@code m.} or
 * {@code music.}): {@code /watch?v=<id>}, {@code /embed/<id>}, {@code /shorts/<id>},
 * {@code /live/<id>} and {@code /v/<id>}. The scheme may be left out. Other query
 * parameters ({@code t}, {@code list}, ...) are ignored.
 */
public final class YoutubeLinks {

    /** Longer input is rejected rather than parsed. */
    public static final int MAX_LENGTH = 300;

    private static final Pattern VIDEO_ID = Pattern.compile("[A-Za-z0-9_-]{11}");
    private static final Pattern SCHEME = Pattern.compile("^[a-zA-Z][a-zA-Z0-9+.-]*://.*");

    private YoutubeLinks() {
    }

    /** The 11-character video id of [link], or null when it isn't a YouTube video link. */
    public static String videoId(String link) {
        if (link == null) {
            return null;
        }
        String trimmed = link.trim();
        if (trimmed.isEmpty() || trimmed.length() > MAX_LENGTH) {
            return null;
        }
        if (!SCHEME.matcher(trimmed).matches()) {
            trimmed = "https://" + trimmed;
        }

        URI uri;
        try {
            uri = new URI(trimmed);
        } catch (URISyntaxException e) {
            return null;
        }
        String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase(Locale.ROOT);
        if ((!scheme.equals("http") && !scheme.equals("https")) || uri.getHost() == null) {
            return null;
        }

        String host = stripSubdomain(uri.getHost().toLowerCase(Locale.ROOT));
        String[] segments = segments(uri.getPath());

        String candidate = null;
        if (host.equals("youtu.be")) {
            candidate = segments.length >= 1 ? segments[0] : null;
        } else if (host.equals("youtube.com") || host.equals("youtube-nocookie.com")) {
            if (segments.length == 1 && segments[0].equals("watch")) {
                candidate = queryParameter(uri.getRawQuery(), "v");
            } else if (segments.length >= 2 && switch (segments[0]) {
                case "embed", "shorts", "live", "v" -> true;
                default -> false;
            }) {
                candidate = segments[1];
            }
        }
        return candidate != null && VIDEO_ID.matcher(candidate).matches() ? candidate : null;
    }

    /** {@code https://www.youtube.com/watch?v=<id>} for [link], or null when it isn't one. */
    public static String canonical(String link) {
        String id = videoId(link);
        return id == null ? null : "https://www.youtube.com/watch?v=" + id;
    }

    private static String stripSubdomain(String host) {
        for (String prefix : new String[] { "www.", "m.", "music." }) {
            if (host.startsWith(prefix)) {
                return host.substring(prefix.length());
            }
        }
        return host;
    }

    private static String[] segments(String path) {
        if (path == null) {
            return new String[0];
        }
        return Arrays.stream(path.split("/")).filter(s -> !s.isEmpty()).toArray(String[]::new);
    }

    private static String queryParameter(String rawQuery, String name) {
        if (rawQuery == null) {
            return null;
        }
        for (String pair : rawQuery.split("&")) {
            int equals = pair.indexOf('=');
            if (equals > 0 && pair.substring(0, equals).equals(name)) {
                return pair.substring(equals + 1);
            }
        }
        return null;
    }
}
