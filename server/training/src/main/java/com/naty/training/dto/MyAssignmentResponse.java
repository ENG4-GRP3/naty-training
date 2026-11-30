package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

/** A task assigned to the caller, and how far they have got with its quiz. */
public record MyAssignmentResponse(
        UUID id,
        UUID taskId,
        String taskName,
        UUID businessId,
        String business,
        String taskStatus,
        String status,
        int attempts,
        Integer bestScore,
        int questionCount,
        LocalDateTime assignedAt,
        LocalDateTime completedAt) {
}
