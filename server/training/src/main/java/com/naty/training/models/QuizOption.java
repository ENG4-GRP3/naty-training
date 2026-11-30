package com.naty.training.models;

import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** One option of a {@link QuizQuestion}; exactly one per question is correct. */
@Entity
@Table(name = "quiz_option")
public class QuizOption {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id_option", nullable = false)
    private UUID id;

    @Column(name = "id_question", nullable = false)
    private UUID questionId;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;

    @Column(name = "label", nullable = false, length = 300)
    private String text;

    @Column(name = "correct", nullable = false)
    private boolean correct;

    public QuizOption() {
    }

    public QuizOption(UUID questionId, int sortOrder, String text, boolean correct) {
        this.questionId = questionId;
        this.sortOrder = sortOrder;
        this.text = text;
        this.correct = correct;
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public UUID getQuestionId() {
        return questionId;
    }

    public void setQuestionId(UUID questionId) {
        this.questionId = questionId;
    }

    public int getSortOrder() {
        return sortOrder;
    }

    public void setSortOrder(int sortOrder) {
        this.sortOrder = sortOrder;
    }

    public String getText() {
        return text;
    }

    public void setText(String text) {
        this.text = text;
    }

    public boolean isCorrect() {
        return correct;
    }

    public void setCorrect(boolean correct) {
        this.correct = correct;
    }
}
