package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

public class AuditServiceTest {

    @Test
    @DisplayName("A quiz event says how the attempt went, in Portuguese")
    public void testQuizDescription() {
        assertEquals("respondeu o questionário e acertou 4 de 5 (80%): aprovado",
                AuditService.quizDescription(4, 5, 80, true));
        assertEquals("respondeu o questionário e acertou 7 de 10 (70%): reprovado",
                AuditService.quizDescription(7, 10, 70, false));
    }

    @Test
    @DisplayName("A change of the quiz video is labelled on the timeline")
    public void testVideoChange() {
        String a = "https://www.youtube.com/watch?v=aqz-KE-bpKQ";
        String b = "https://www.youtube.com/watch?v=YE7VzlLtp-4";

        assertNull(AuditService.videoChange(null, null));
        assertNull(AuditService.videoChange(a, a));
        assertEquals("adicionou um vídeo ao questionário", AuditService.videoChange(null, a));
        assertEquals("trocou o vídeo do questionário", AuditService.videoChange(a, b));
        assertEquals("removeu o vídeo do questionário", AuditService.videoChange(a, null));
    }
}
