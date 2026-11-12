package com.naty.training.models;

import java.io.Serializable;
import java.util.Objects;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;

/** The option a person picked for one question in one attempt: what they answered. */
@Entity
@IdClass(QuizAttemptAnswer.Key.class)
@Table(name = "quiz_attempt_answer")
public class QuizAttemptAnswer {

    @Id
    @Column(name = "id_attempt", nullable = false)
    private UUID attemptId;

    @Id
    @Column(name = "id_question", nullable = false)
    private UUID questionId;

    @Column(name = "id_option", nullable = false)
    private UUID optionId;

    @Column(name = "correct", nullable = false)
    private boolean correct;

    public QuizAttemptAnswer() {
    }

    public QuizAttemptAnswer(UUID attemptId, UUID questionId, UUID optionId, boolean correct) {
        this.attemptId = attemptId;
        this.questionId = questionId;
        this.optionId = optionId;
        this.correct = correct;
    }

    public UUID getAttemptId() {
        return attemptId;
    }

    public UUID getQuestionId() {
        return questionId;
    }

    public UUID getOptionId() {
        return optionId;
    }

    public boolean isCorrect() {
        return correct;
    }

    /** Composite key: one answer per question per attempt. */
    public static class Key implements Serializable {

        private static final long serialVersionUID = 1L;

        private UUID attemptId;
        private UUID questionId;

        public Key() {
        }

        public Key(UUID attemptId, UUID questionId) {
            this.attemptId = attemptId;
            this.questionId = questionId;
        }

        @Override
        public boolean equals(Object other) {
            if (this == other)
                return true;
            if (!(other instanceof Key key))
                return false;
            return Objects.equals(attemptId, key.attemptId) && Objects.equals(questionId, key.questionId);
        }

        @Override
        public int hashCode() {
            return Objects.hash(attemptId, questionId);
        }
    }
}
