package com.naty.training.controllers;

import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.dto.AssigneeProgressResponse;
import com.naty.training.dto.AssigneeRequest;
import com.naty.training.dto.QuizRequest;
import com.naty.training.dto.QuizResponse;
import com.naty.training.dto.TaskResponse;
import com.naty.training.services.AssignmentService;
import com.naty.training.services.QuizService;
import com.naty.training.services.TaskService;

/**
 * A task's quiz and who it is assigned to. Kept apart from {@code PUT /task/{id}}, which
 * replaces the whole task, so that clients doing so cannot wipe either one.
 */
@RestController
@RequestMapping("/task/{id}")
public class TaskQuizController {

    @Autowired
    private QuizService quizService;

    @Autowired
    private AssignmentService assignmentService;

    @Autowired
    private TaskService taskService;

    /** The quiz with its correct options marked. ADMIN and SUPERVISOR. */
    @GetMapping("/quiz")
    public QuizResponse quiz(@PathVariable UUID id) {
        return quizService.getQuiz(id);
    }

    /** Replaces the quiz; an empty list removes it. ADMIN only; 409 once someone answered it. */
    @PutMapping("/quiz")
    public QuizResponse replaceQuiz(@PathVariable UUID id, @RequestBody QuizRequest request) {
        return quizService.replaceQuiz(id, request);
    }

    /** Assigns the task to a person or a queue, or unassigns it. ADMIN only. */
    @PutMapping("/assignment")
    public TaskResponse assign(@PathVariable UUID id, @RequestBody(required = false) AssigneeRequest request) {
        return taskService.toResponse(assignmentService.assign(id, request));
    }

    /** Each person the task reaches, and how far they have got. ADMIN and SUPERVISOR. */
    @GetMapping("/assignments")
    public List<AssigneeProgressResponse> progress(@PathVariable UUID id) {
        return assignmentService.progress(id);
    }
}
