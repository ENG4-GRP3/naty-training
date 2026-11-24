package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullAndEmptySource;
import org.junit.jupiter.params.provider.ValueSource;

/** The same cases as the mobile app's {@code test/utils/youtube_test.dart}. */
public class YoutubeLinksTest {

    private static final String ID = "aqz-KE-bpKQ";

    @ParameterizedTest
    @DisplayName("Every common form of a video link gives its id")
    @ValueSource(strings = {
            "https://www.youtube.com/watch?v=aqz-KE-bpKQ",
            "http://youtube.com/watch?v=aqz-KE-bpKQ",
            "https://m.youtube.com/watch?v=aqz-KE-bpKQ",
            "https://music.youtube.com/watch?v=aqz-KE-bpKQ",
            "www.youtube.com/watch?v=aqz-KE-bpKQ",
            "youtube.com/watch?feature=share&v=aqz-KE-bpKQ",
            "https://www.youtube.com/watch?v=aqz-KE-bpKQ&t=30s",
            "https://www.youtube.com/watch?v=aqz-KE-bpKQ&list=PL590L5WQmH8fJ54F369BLDSqIwcs-TCfs",
            "HTTPS://WWW.YOUTUBE.COM/watch?v=aqz-KE-bpKQ",
            "https://youtu.be/aqz-KE-bpKQ",
            "youtu.be/aqz-KE-bpKQ?si=abc&t=12",
            "https://www.youtube.com/embed/aqz-KE-bpKQ",
            "https://www.youtube-nocookie.com/embed/aqz-KE-bpKQ?rel=0",
            "https://www.youtube.com/shorts/aqz-KE-bpKQ",
            "https://www.youtube.com/live/aqz-KE-bpKQ?feature=share",
            "https://www.youtube.com/v/aqz-KE-bpKQ",
            "  https://youtu.be/aqz-KE-bpKQ  ",
    })
    public void testAccepted(String link) {
        assertEquals(ID, YoutubeLinks.videoId(link));
        assertEquals("https://www.youtube.com/watch?v=" + ID, YoutubeLinks.canonical(link));
    }

    @ParameterizedTest
    @DisplayName("Anything else is not a video link")
    @NullAndEmptySource
    @ValueSource(strings = {
            "   ",
            "aqz-KE-bpKQ",
            "https://vimeo.com/76979871",
            "https://notyoutube.com/watch?v=aqz-KE-bpKQ",
            "https://youtube.com.evil.com/watch?v=aqz-KE-bpKQ",
            "https://www.youtube.com/watch?v=short",
            "https://www.youtube.com/watch?v=aqz-KE-bpKQX",
            "https://www.youtube.com/watch?v=aqz-KE-bp%KQ",
            "https://www.youtube.com/playlist?list=PL590L5WQmH8fJ54F369BLDSqIwcs-TCfs",
            "https://www.youtube.com/@BlenderStudio",
            "https://www.youtube.com/watch",
            "https://youtu.be/",
            "ftp://youtu.be/aqz-KE-bpKQ",
            "javascript:alert(1)",
    })
    public void testRejected(String link) {
        assertNull(YoutubeLinks.videoId(link));
        assertNull(YoutubeLinks.canonical(link));
    }

    @Test
    @DisplayName("Overlong input is refused")
    public void testTooLong() {
        assertNull(YoutubeLinks.videoId("https://youtu.be/" + ID + "?x=" + "a".repeat(YoutubeLinks.MAX_LENGTH)));
    }
}
