package com.naty.training.models;

import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/**
 * One multiple-choice question of a task's quiz. The task is a plain id: deleting
 * the task removes its questions in the database (ON DELETE CASCADE).
 */
@Entity
@Table(name = "quiz_question")
public class QuizQuestion {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id_question", nullable = false)
    private UUID id;

    @Column(name = "id_task", nullable = false)
    private UUID taskId;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;

    @Column(name = "statement", nullable = false, length = 500)
    private String statement;

    public QuizQuestion() {
    }

    public QuizQuestion(UUID taskId, int sortOrder, String statement) {
        this.taskId = taskId;
        this.sortOrder = sortOrder;
        this.statement = statement;
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public UUID getTaskId() {
        return taskId;
    }

    public void setTaskId(UUID taskId) {
        this.taskId = taskId;
    }

    public int getSortOrder() {
        return sortOrder;
    }

    public void setSortOrder(int sortOrder) {
        this.sortOrder = sortOrder;
    }

    public String getStatement() {
        return statement;
    }

    public void setStatement(String statement) {
        this.statement = statement;
    }
}
