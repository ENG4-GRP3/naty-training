package com.naty.training.dto;

import java.util.List;

/**
 * A whole quiz, in order. Each question needs at least two options and exactly one
 * correct option. An empty list removes the quiz, and its video with it.
 *
 * @param videoUrl a YouTube link shown before the questions; null or blank for none.
 *                 Needs at least one question.
 */
public record QuizRequest(List<Question> questions, String videoUrl) {

    /** A quiz without a video. */
    public QuizRequest(List<Question> questions) {
        this(questions, null);
    }

    public record Question(String statement, List<Option> options) {
    }

    public record Option(String text, boolean correct) {
    }
}
