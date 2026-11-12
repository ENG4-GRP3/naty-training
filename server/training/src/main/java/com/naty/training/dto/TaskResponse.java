package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

import com.naty.training.models.Business;
import com.naty.training.models.Task;

/**
 * Response view of a Task. The associated business is flattened to its id and
 * name so the JPA entity graph (Task -> Business -> tasks -> ...) is never
 * serialized directly.
 */
public record TaskResponse(
        UUID id,
        String name,
        String responsible,
        UUID businessId,
        String business,
        String step,
        String department,
        String status,
        LocalDateTime createdAt,
        LocalDateTime completeAt) {

    public static TaskResponse from(Task task) {
        Business business = task.getBusiness();
        return new TaskResponse(
                task.getId(),
                task.getName(),
                task.getResponsible(),
                business != null ? business.getId() : null,
                business != null ? business.getName() : null,
                task.getStep(),
                task.getDepartment(),
                task.getStatus(),
                task.getCreatedAt(),
                task.getCompleteAt());
    }
}
