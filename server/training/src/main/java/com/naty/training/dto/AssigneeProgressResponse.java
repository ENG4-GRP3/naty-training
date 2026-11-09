package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * One person's progress on a task, for the admin.
 *
 * @param via        {@code USER} when assigned directly, {@code QUEUE} when through a queue
 * @param department the queue's name when {@code via} is {@code QUEUE}
 */
public record AssigneeProgressResponse(
        UUID assignmentId,
        UUID personId,
        String personName,
        String via,
        String department,
        String status,
        int attempts,
        Integer bestScore,
        LocalDateTime lastAttemptAt,
        LocalDateTime completedAt) {
}
