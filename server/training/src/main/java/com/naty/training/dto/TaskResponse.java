package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

import com.naty.training.models.Business;
import com.naty.training.models.Task;

/**
 * Response view of a Task. The associated business is flattened to its id and
 * name so the JPA entity graph (Task -> Business -> tasks -> ...) is never
 * serialized directly.
 *
 * @param assignee          who the task is assigned to, or null
 * @param quizQuestionCount how many questions its quiz has; 0 when it has none
 * @param progress          how many people it reaches and how far they have got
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
        LocalDateTime completeAt,
        Assignee assignee,
        int quizQuestionCount,
        Progress progress) {

    /** {@code type} is {@code USER} or {@code QUEUE}; {@code id} is the person's or the queue's. */
    public record Assignee(String type, UUID id, String name) {
    }

    /**
     * @param assigned   people the task reaches
     * @param completed  of those, how many passed the quiz
     * @param inProgress of those, how many tried and have not passed yet
     */
    public record Progress(int assigned, int completed, int inProgress) {

        public static final Progress NONE = new Progress(0, 0, 0);
    }

    /** Without assignee details or progress, for when those are not needed. */
    public static TaskResponse from(Task task) {
        return from(task, null, 0, Progress.NONE);
    }

    public static TaskResponse from(Task task, Assignee assignee, int quizQuestionCount, Progress progress) {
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
                task.getCompleteAt(),
                assignee,
                quizQuestionCount,
                progress != null ? progress : Progress.NONE);
    }
}
