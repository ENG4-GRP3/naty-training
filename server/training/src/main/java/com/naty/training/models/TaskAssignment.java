package com.naty.training.models;

import java.time.LocalDateTime;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;

/**
 * One person a task reaches, directly or through a queue, and how far they have got
 * with its quiz. Kept in step with the task's assignee by {@code AssignmentService}.
 */
@Entity
@Table(name = "task_assignment")
public class TaskAssignment {

    public static final String PENDING = "pendente";
    public static final String IN_PROGRESS = "em andamento";
    public static final String COMPLETED = "concluido";

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id_assignment", nullable = false)
    private UUID id;

    @Column(name = "id_task", nullable = false)
    private UUID taskId;

    @Column(name = "id_person", nullable = false)
    private UUID personId;

    /** The queue it came through; null when the task was assigned to the person. */
    @Column(name = "id_department")
    private UUID departmentId;

    @Column(name = "status", nullable = false, length = 20)
    private String status = PENDING;

    @Column(name = "attempts", nullable = false)
    private int attempts;

    @Column(name = "best_score")
    private Integer bestScore;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "last_attempt_at")
    private LocalDateTime lastAttemptAt;

    @Column(name = "completed_at")
    private LocalDateTime completedAt;

    public TaskAssignment() {
    }

    public TaskAssignment(UUID taskId, UUID personId, UUID departmentId) {
        this.taskId = taskId;
        this.personId = personId;
        this.departmentId = departmentId;
    }

    @PrePersist
    protected void onCreate() {
        if (createdAt == null) {
            createdAt = LocalDateTime.now();
        }
    }

    public boolean isCompleted() {
        return COMPLETED.equals(status);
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

    public UUID getPersonId() {
        return personId;
    }

    public void setPersonId(UUID personId) {
        this.personId = personId;
    }

    public UUID getDepartmentId() {
        return departmentId;
    }

    public void setDepartmentId(UUID departmentId) {
        this.departmentId = departmentId;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public int getAttempts() {
        return attempts;
    }

    public void setAttempts(int attempts) {
        this.attempts = attempts;
    }

    public Integer getBestScore() {
        return bestScore;
    }

    public void setBestScore(Integer bestScore) {
        this.bestScore = bestScore;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }

    public void setCreatedAt(LocalDateTime createdAt) {
        this.createdAt = createdAt;
    }

    public LocalDateTime getLastAttemptAt() {
        return lastAttemptAt;
    }

    public void setLastAttemptAt(LocalDateTime lastAttemptAt) {
        this.lastAttemptAt = lastAttemptAt;
    }

    public LocalDateTime getCompletedAt() {
        return completedAt;
    }

    public void setCompletedAt(LocalDateTime completedAt) {
        this.completedAt = completedAt;
    }
}
