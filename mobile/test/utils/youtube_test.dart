import 'package:flutter_test/flutter_test.dart';
import 'package:training/utils/youtube.dart';

/// The same cases as the server's `YoutubeLinksTest`.
void main() {
  const id = 'aqz-KE-bpKQ';

  test('every common form of a video link gives its id', () {
    const accepted = [
      'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
      'http://youtube.com/watch?v=aqz-KE-bpKQ',
      'https://m.youtube.com/watch?v=aqz-KE-bpKQ',
      'https://music.youtube.com/watch?v=aqz-KE-bpKQ',
      'www.youtube.com/watch?v=aqz-KE-bpKQ',
      'youtube.com/watch?feature=share&v=aqz-KE-bpKQ',
      'https://www.youtube.com/watch?v=aqz-KE-bpKQ&t=30s',
      'https://www.youtube.com/watch?v=aqz-KE-bpKQ&list=PL590L5WQmH8fJ54F369BLDSqIwcs-TCfs',
      'HTTPS://WWW.YOUTUBE.COM/watch?v=aqz-KE-bpKQ',
      'https://youtu.be/aqz-KE-bpKQ',
      'youtu.be/aqz-KE-bpKQ?si=abc&t=12',
      'https://www.youtube.com/embed/aqz-KE-bpKQ',
      'https://www.youtube-nocookie.com/embed/aqz-KE-bpKQ?rel=0',
      'https://www.youtube.com/shorts/aqz-KE-bpKQ',
      'https://www.youtube.com/live/aqz-KE-bpKQ?feature=share',
      'https://www.youtube.com/v/aqz-KE-bpKQ',
      '  https://youtu.be/aqz-KE-bpKQ  ',
    ];
    for (final link in accepted) {
      expect(youtubeVideoId(link), id, reason: link);
      expect(
        youtubeCanonicalUrl(link),
        'https://www.youtube.com/watch?v=$id',
        reason: link,
      );
    }
  });

  test('anything else is not a video link', () {
    const rejected = [
      null,
      '',
      '   ',
      'aqz-KE-bpKQ',
      'https://vimeo.com/76979871',
      'https://notyoutube.com/watch?v=aqz-KE-bpKQ',
      'https://youtube.com.evil.com/watch?v=aqz-KE-bpKQ',
      'https://www.youtube.com/watch?v=short',
      'https://www.youtube.com/watch?v=aqz-KE-bpKQX',
      'https://www.youtube.com/watch?v=aqz-KE-bp%KQ',
      'https://www.youtube.com/playlist?list=PL590L5WQmH8fJ54F369BLDSqIwcs-TCfs',
      'https://www.youtube.com/@BlenderStudio',
      'https://www.youtube.com/watch',
      'https://youtu.be/',
      'ftp://youtu.be/aqz-KE-bpKQ',
      'javascript:alert(1)',
    ];
    for (final link in rejected) {
      expect(youtubeVideoId(link), isNull, reason: link);
      expect(youtubeCanonicalUrl(link), isNull, reason: link);
    }
  });

  test('overlong input is refused', () {
    expect(
      youtubeVideoId('https://youtu.be/$id?x=${'a' * youtubeLinkMaxLength}'),
      isNull,
    );
  });
}
