package com.naty.training.dto;

import java.util.List;
import java.util.UUID;

import com.fasterxml.jackson.annotation.JsonInclude;

/**
 * A task's quiz as its author sees it, with the correct option marked.
 *
 * @param locked   whether someone has already answered it, so it can no longer change
 * @param videoUrl the canonical YouTube link shown before the questions, or null
 */
public record QuizResponse(UUID taskId, List<Question> questions, boolean locked, String videoUrl) {

    public record Question(UUID id, String statement, List<Option> options) {
    }

    /** {@code correct} is left out when the quiz is shown to the person answering it. */
    @JsonInclude(JsonInclude.Include.NON_NULL)
    public record Option(UUID id, String text, Boolean correct) {
    }
}
