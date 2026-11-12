package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Request payload for creating/updating a Task. Carries the business as an id
 * instead of a nested entity so the service can resolve the managed
 * {@code Business} itself, avoiding ambiguous deserialization of the relation.
 *
 * <p>{@code assignee} and {@code quiz} are read by {@code POST /task} only, so a task
 * is created with them in one go. {@code PUT /task/{id}} ignores them, so clients
 * that replace the whole task cannot wipe them; they change through
 * {@code PUT /task/{id}/assignment} and {@code PUT /task/{id}/quiz}.
 */
public record TaskRequest(
        String name,
        String responsible,
        UUID businessId,
        String step,
        String department,
        String status,
        LocalDateTime completeAt,
        AssigneeRequest assignee,
        QuizRequest quiz) {

    /** A task with no assignee and no quiz. */
    public TaskRequest(String name, String responsible, UUID businessId, String step, String department,
            String status, LocalDateTime completeAt) {
        this(name, responsible, businessId, step, department, status, completeAt, null, null);
    }
}
