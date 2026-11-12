package com.naty.training.dto;

import java.util.List;
import java.util.UUID;

/** The option chosen for every question of a quiz. */
public record QuizAttemptRequest(List<Answer> answers) {

    public record Answer(UUID questionId, UUID optionId) {
    }
}
