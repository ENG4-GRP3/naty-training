package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertEquals;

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
}
