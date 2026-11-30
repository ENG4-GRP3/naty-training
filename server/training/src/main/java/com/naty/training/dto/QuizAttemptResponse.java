package com.naty.training.dto;

import java.util.List;
import java.util.UUID;

/**
 * How an attempt went.
 *
 * @param score            percentage of correct answers, rounded down
 * @param assignmentStatus the caller's progress after this attempt
 * @param taskStatus       the task's status after this attempt; it moves on its own
 *                         once everyone it reaches has passed
 */
public record QuizAttemptResponse(
        UUID attemptId,
        int correct,
        int total,
        int score,
        boolean passed,
        int passPercent,
        List<QuestionResult> results,
        String assignmentStatus,
        String taskStatus) {

    public record QuestionResult(UUID questionId, boolean correct) {
    }
}
