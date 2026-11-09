package com.naty.training.dto;

import java.util.List;

/**
 * A whole quiz, in order. Each question needs at least two options and exactly one
 * correct option. An empty list removes the quiz.
 */
public record QuizRequest(List<Question> questions) {

    public record Question(String statement, List<Option> options) {
    }

    public record Option(String text, boolean correct) {
    }
}
