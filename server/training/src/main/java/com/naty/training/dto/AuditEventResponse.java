package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * One entry in the deployment timeline (audit trail). Each entry is derived from an
 * Envers revision of a {@code Task} or a {@code QuizAttempt}: <em>who</em>
 * ({@code actor}) did <em>what</em> ({@code action} / {@code description}) and
 * <em>when</em> ({@code at}), plus the task snapshot at that point in time.
 *
 * @param id    unique per event. Key on it, not on {@code rev}: an attempt and the
 *              task status change it causes share one revision
 * @param score the attempt's percentage, for quiz events; null otherwise
 */
public record AuditEventResponse(
        String id,
        long rev,
        LocalDateTime at,
        String actor,
        UUID taskId,
        String taskName,
        UUID businessId,
        String business,
        String department,
        String status,
        AuditAction action,
        String description,
        Integer score) {

    /** Coarse classification of a timeline event, used by the frontend for icons/colors. */
    public enum AuditAction {
        CREATED,
        MOVED,
        SCHEDULED,
        STEP_COMPLETED,
        STEP_REOPENED,
        CANCELLED,
        RESTORED,
        UPDATED,
        DELETED,
        ASSIGNED,
        QUIZ_PASSED,
        QUIZ_FAILED
    }
}
