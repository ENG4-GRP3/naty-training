package com.naty.training.controllers;

import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.dto.AssignmentQuizResponse;
import com.naty.training.dto.MyAssignmentResponse;
import com.naty.training.dto.QuizAttemptRequest;
import com.naty.training.dto.QuizAttemptResponse;
import com.naty.training.services.AssignmentService;
import com.naty.training.services.QuizService;

/**
 * The caller's own assigned tasks and their quizzes. Any role may use it, but only
 * ever sees and answers what was assigned to them.
 */
@RestController
@RequestMapping("/user/me/assignments")
public class MyAssignmentController {

    @Autowired
    private AssignmentService assignmentService;

    @Autowired
    private QuizService quizService;

    @GetMapping
    public List<MyAssignmentResponse> mine() {
        return assignmentService.mine();
    }

    /** The quiz to answer, without its answers. */
    @GetMapping("/{id}/quiz")
    public AssignmentQuizResponse quiz(@PathVariable UUID id) {
        return quizService.quizFor(id);
    }

    /** Grades one attempt; passing (over 70%) completes the assignment. */
    @PostMapping("/{id}/attempts")
    public QuizAttemptResponse submit(@PathVariable UUID id, @RequestBody QuizAttemptRequest request) {
        return quizService.submit(id, request);
    }
}
