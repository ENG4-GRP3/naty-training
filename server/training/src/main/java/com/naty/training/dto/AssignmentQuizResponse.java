package com.naty.training.dto;

import java.util.List;
import java.util.UUID;

/**
 * The quiz of one of the caller's assignments, ready to answer: the options carry no
 * hint of which one is correct.
 *
 * @param passPercent the score has to be strictly above this to pass
 * @param videoUrl    the canonical YouTube link to watch before answering, or null
 */
public record AssignmentQuizResponse(
        UUID assignmentId,
        UUID taskId,
        String taskName,
        String status,
        int attempts,
        Integer bestScore,
        int passPercent,
        List<QuizResponse.Question> questions,
        String videoUrl) {
}
