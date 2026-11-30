package com.naty.training.services;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.dto.AssignmentQuizResponse;
import com.naty.training.dto.QuizAttemptRequest;
import com.naty.training.dto.QuizAttemptResponse;
import com.naty.training.dto.QuizAttemptResponse.QuestionResult;
import com.naty.training.dto.QuizRequest;
import com.naty.training.dto.QuizResponse;
import com.naty.training.exception.AssignmentNotFoundException;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
import com.naty.training.exception.ForbiddenException;
import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.models.QuizAttempt;
import com.naty.training.models.QuizAttemptAnswer;
import com.naty.training.models.QuizOption;
import com.naty.training.models.QuizQuestion;
import com.naty.training.models.Task;
import com.naty.training.models.TaskAssignment;
import com.naty.training.models.User;
import com.naty.training.repository.QuizAttemptAnswerRepository;
import com.naty.training.repository.QuizAttemptRepository;
import com.naty.training.repository.QuizOptionRepository;
import com.naty.training.repository.QuizQuestionRepository;
import com.naty.training.repository.TaskAssignmentRepository;
import com.naty.training.repository.TaskRepository;

/**
 * A task's quiz: writing it, showing it, and grading answers. Grading happens only
 * here; the person answering never receives which option is correct.
 */
@Service
public class QuizService {

    /** The score has to be strictly above this to pass: 7 of 10 fails, 3 of 4 passes. */
    public static final int PASS_PERCENT = 70;

    static final int MAX_QUESTIONS = 50;
    static final int MAX_OPTIONS = 10;
    static final int MAX_STATEMENT = 500;
    static final int MAX_OPTION_TEXT = 300;

    static final String INVALID_VIDEO = "Informe um link válido do YouTube.";
    static final String VIDEO_WITHOUT_QUESTIONS = "Adicione pelo menos uma pergunta para incluir um vídeo.";

    @Autowired
    private TaskRepository taskRepository;

    @Autowired
    private QuizQuestionRepository questionRepository;

    @Autowired
    private QuizOptionRepository optionRepository;

    @Autowired
    private TaskAssignmentRepository assignmentRepository;

    @Autowired
    private QuizAttemptRepository attemptRepository;

    @Autowired
    private QuizAttemptAnswerRepository answerRepository;

    @Autowired
    private AssignmentService assignmentService;

    @Autowired
    private CurrentUserService currentUser;

    /** Whether [correct] answers out of [total] pass. */
    public static boolean passes(int correct, int total) {
        return total > 0 && correct * 100 > total * PASS_PERCENT;
    }

    /** The percentage of [correct] answers, rounded down. */
    public static int percent(int correct, int total) {
        return total == 0 ? 0 : correct * 100 / total;
    }

    /** {@code GET /task/{id}/quiz}: the quiz with its answers. ADMIN and SUPERVISOR. */
    @Transactional(readOnly = true)
    public QuizResponse getQuiz(UUID taskId) {
        currentUser.requirePrivileged();
        Task task = requireTask(taskId);
        return view(task, true, isLocked(taskId));
    }

    /**
     * {@code PUT /task/{id}/quiz}: replaces the quiz and its video, or removes both when
     * empty. ADMIN only. The video locks with the questions: once someone has answered,
     * neither changes, so the task keeps showing what they were taught.
     */
    @Transactional
    public QuizResponse replaceQuiz(UUID taskId, QuizRequest request) {
        currentUser.requireAdmin();
        Task task = requireTask(taskId);
        if (isLocked(taskId)) {
            throw new ConflictException("Este questionário já foi respondido e não pode mais ser alterado.");
        }
        validate(request);

        questionRepository.deleteByTaskId(taskId);
        writeQuiz(taskId, request);
        // Saved only when it differs, so an unchanged video adds no timeline event
        String videoUrl = videoUrlFor(request);
        if (!Objects.equals(task.getQuizVideoUrl(), videoUrl)) {
            task.setQuizVideoUrl(videoUrl);
            taskRepository.save(task);
        }
        return view(task, true, false);
    }

    /**
     * Checks a quiz before anything is saved. An empty list is valid: it means no quiz.
     * Messages name the question and option by position, as the form shows them. A video
     * link is checked last, and needs at least one question.
     */
    public void validate(QuizRequest request) {
        if (request == null || request.questions() == null) {
            throw new BusinessException("Envie as perguntas do questionário.");
        }
        List<QuizRequest.Question> questions = request.questions();
        if (questions.size() > MAX_QUESTIONS) {
            throw new BusinessException("O questionário pode ter no máximo " + MAX_QUESTIONS + " perguntas.");
        }

        for (int i = 0; i < questions.size(); i++) {
            int number = i + 1;
            QuizRequest.Question question = questions.get(i);
            if (question == null || isBlank(question.statement())) {
                throw new BusinessException("Escreva o enunciado da pergunta " + number + ".");
            }
            if (question.statement().trim().length() > MAX_STATEMENT) {
                throw new BusinessException("O enunciado da pergunta " + number + " passa de "
                        + MAX_STATEMENT + " caracteres.");
            }

            List<QuizRequest.Option> options = question.options() == null ? List.of() : question.options();
            if (options.size() < 2) {
                throw new BusinessException("A pergunta " + number + " precisa de pelo menos 2 alternativas.");
            }
            if (options.size() > MAX_OPTIONS) {
                throw new BusinessException("A pergunta " + number + " pode ter no máximo " + MAX_OPTIONS
                        + " alternativas.");
            }

            int correct = 0;
            for (int j = 0; j < options.size(); j++) {
                QuizRequest.Option option = options.get(j);
                if (option == null || isBlank(option.text())) {
                    throw new BusinessException("Preencha a alternativa " + (j + 1) + " da pergunta " + number + ".");
                }
                if (option.text().trim().length() > MAX_OPTION_TEXT) {
                    throw new BusinessException("A alternativa " + (j + 1) + " da pergunta " + number
                            + " passa de " + MAX_OPTION_TEXT + " caracteres.");
                }
                if (option.correct()) {
                    correct++;
                }
            }
            if (correct != 1) {
                throw new BusinessException("Marque exatamente uma alternativa correta na pergunta " + number + ".");
            }
        }

        if (!isBlank(request.videoUrl())) {
            if (YoutubeLinks.videoId(request.videoUrl()) == null) {
                throw new BusinessException(INVALID_VIDEO);
            }
            if (questions.isEmpty()) {
                throw new BusinessException(VIDEO_WITHOUT_QUESTIONS);
            }
        }
    }

    /**
     * The video link to store for an already validated [request]: its canonical form, or
     * null when it has none or has no questions (removing the quiz removes its video).
     */
    String videoUrlFor(QuizRequest request) {
        if (request == null || request.questions() == null || request.questions().isEmpty()) {
            return null;
        }
        return YoutubeLinks.canonical(request.videoUrl());
    }

    /** Whether [request] carries a video link, so it counts as a quiz even with no questions. */
    static boolean hasVideo(QuizRequest request) {
        return request != null && !isBlank(request.videoUrl());
    }

    /** Saves an already validated [request] as the quiz of a task that has none. */
    void writeQuiz(UUID taskId, QuizRequest request) {
        List<QuizRequest.Question> questions = request.questions();
        for (int i = 0; i < questions.size(); i++) {
            QuizRequest.Question question = questions.get(i);
            QuizQuestion saved = questionRepository.save(new QuizQuestion(taskId, i, question.statement().trim()));

            List<QuizOption> options = new ArrayList<>();
            for (int j = 0; j < question.options().size(); j++) {
                QuizRequest.Option option = question.options().get(j);
                options.add(new QuizOption(saved.getId(), j, option.text().trim(), option.correct()));
            }
            optionRepository.saveAll(options);
        }
    }

    /** {@code GET /user/me/assignments/{id}/quiz}: the quiz, without its answers. Owner only. */
    @Transactional(readOnly = true)
    public AssignmentQuizResponse quizFor(UUID assignmentId) {
        TaskAssignment assignment = ownAssignment(assignmentId);
        Task task = requireTask(assignment.getTaskId());
        return new AssignmentQuizResponse(
                assignment.getId(),
                task.getId(),
                task.getName(),
                assignment.getStatus(),
                assignment.getAttempts(),
                assignment.getBestScore(),
                PASS_PERCENT,
                view(task, false, false).questions(),
                task.getQuizVideoUrl());
    }

    /**
     * {@code POST /user/me/assignments/{id}/attempts}: grades one attempt. Owner only.
     * Saves the attempt and every answer, updates the person's progress, and moves the
     * task on if this was the last person it was waiting for.
     */
    @Transactional
    public QuizAttemptResponse submit(UUID assignmentId, QuizAttemptRequest request) {
        TaskAssignment assignment = ownAssignment(assignmentId);
        Task task = requireTask(assignment.getTaskId());
        if (AssignmentService.TASK_CANCELLED.equals(task.getStatus())) {
            throw new BusinessException("Esta tarefa foi cancelada.");
        }
        if (assignment.isCompleted()) {
            throw new ConflictException("Você já foi aprovado neste questionário.");
        }

        List<QuizQuestion> questions = questionRepository.findByTaskIdOrderBySortOrderAsc(task.getId());
        if (questions.isEmpty()) {
            throw new BusinessException("Esta tarefa não tem questionário.");
        }
        Map<UUID, UUID> chosen = answersOf(request, questions);
        Map<UUID, QuizOption> options = optionRepository
                .findByQuestionIdInOrderBySortOrderAsc(questions.stream().map(QuizQuestion::getId).toList())
                .stream()
                .collect(Collectors.toMap(QuizOption::getId, Function.identity()));

        List<QuestionResult> results = new ArrayList<>();
        int correct = 0;
        for (int i = 0; i < questions.size(); i++) {
            QuizQuestion question = questions.get(i);
            QuizOption option = options.get(chosen.get(question.getId()));
            if (option == null || !option.getQuestionId().equals(question.getId())) {
                throw new BusinessException("A resposta da pergunta " + (i + 1) + " não é uma das alternativas dela.");
            }
            results.add(new QuestionResult(question.getId(), option.isCorrect()));
            if (option.isCorrect()) {
                correct++;
            }
        }

        int total = questions.size();
        int score = percent(correct, total);
        boolean passed = passes(correct, total);
        LocalDateTime now = LocalDateTime.now();

        QuizAttempt attempt = new QuizAttempt();
        attempt.setAssignmentId(assignment.getId());
        attempt.setTaskId(task.getId());
        attempt.setPersonId(assignment.getPersonId());
        attempt.setCorrectCount(correct);
        attempt.setTotalCount(total);
        attempt.setScore(score);
        attempt.setPassed(passed);
        attempt.setSubmittedAt(now);
        QuizAttempt saved = attemptRepository.save(attempt);

        List<QuizAttemptAnswer> answers = new ArrayList<>();
        for (QuizQuestion question : questions) {
            UUID optionId = chosen.get(question.getId());
            answers.add(new QuizAttemptAnswer(saved.getId(), question.getId(), optionId,
                    options.get(optionId).isCorrect()));
        }
        answerRepository.saveAll(answers);

        assignment.setAttempts(assignment.getAttempts() + 1);
        assignment.setLastAttemptAt(now);
        if (assignment.getBestScore() == null || score > assignment.getBestScore()) {
            assignment.setBestScore(score);
        }
        if (passed) {
            assignment.setStatus(TaskAssignment.COMPLETED);
            assignment.setCompletedAt(now);
        } else {
            assignment.setStatus(TaskAssignment.IN_PROGRESS);
        }
        assignmentRepository.save(assignment);

        assignmentService.refreshTaskStatus(task);

        return new QuizAttemptResponse(saved.getId(), correct, total, score, passed, PASS_PERCENT, results,
                assignment.getStatus(), task.getStatus());
    }

    /** One chosen option per question, for every question and nothing else. */
    private Map<UUID, UUID> answersOf(QuizAttemptRequest request, List<QuizQuestion> questions) {
        if (request == null || request.answers() == null) {
            throw new BusinessException("Responda todas as perguntas antes de enviar.");
        }
        Set<UUID> questionIds = questions.stream().map(QuizQuestion::getId).collect(Collectors.toSet());
        Map<UUID, UUID> chosen = new HashMap<>();
        for (QuizAttemptRequest.Answer answer : request.answers()) {
            if (answer == null || answer.questionId() == null || answer.optionId() == null) {
                throw new BusinessException("Há uma resposta sem pergunta ou sem alternativa.");
            }
            if (!questionIds.contains(answer.questionId())) {
                throw new BusinessException("Uma das respostas é de uma pergunta que não está neste questionário.");
            }
            if (chosen.put(answer.questionId(), answer.optionId()) != null) {
                throw new BusinessException("Envie uma única resposta por pergunta.");
            }
        }
        if (chosen.size() < questionIds.size()) {
            throw new BusinessException("Responda todas as perguntas antes de enviar.");
        }
        return chosen;
    }

    /** [assignmentId], provided it is the caller's. */
    private TaskAssignment ownAssignment(UUID assignmentId) {
        TaskAssignment assignment = assignmentRepository.findById(assignmentId)
                .orElseThrow(() -> new AssignmentNotFoundException(assignmentId));
        User me = currentUser.person();
        if (!assignment.getPersonId().equals(me.getId())) {
            throw new ForbiddenException("Esta tarefa não foi atribuída a você.");
        }
        return assignment;
    }

    /** Someone has answered it, so changing it would invalidate their answers. */
    private boolean isLocked(UUID taskId) {
        return assignmentRepository.existsByTaskIdAndAttemptsGreaterThan(taskId, 0);
    }

    private Task requireTask(UUID taskId) {
        return taskRepository.findById(taskId).orElseThrow(() -> new TaskNotFoundException(taskId));
    }

    /** The quiz in order; [withAnswers] marks the correct option, for its author. */
    private QuizResponse view(Task task, boolean withAnswers, boolean locked) {
        UUID taskId = task.getId();
        List<QuizQuestion> questions = questionRepository.findByTaskIdOrderBySortOrderAsc(taskId);
        Map<UUID, List<QuizResponse.Option>> optionsByQuestion = new LinkedHashMap<>();
        if (!questions.isEmpty()) {
            for (QuizOption option : optionRepository.findByQuestionIdInOrderBySortOrderAsc(
                    questions.stream().map(QuizQuestion::getId).toList())) {
                optionsByQuestion.computeIfAbsent(option.getQuestionId(), id -> new ArrayList<>())
                        .add(new QuizResponse.Option(option.getId(), option.getText(),
                                withAnswers ? option.isCorrect() : null));
            }
        }

        List<QuizResponse.Question> view = questions.stream()
                .map(question -> new QuizResponse.Question(question.getId(), question.getStatement(),
                        optionsByQuestion.getOrDefault(question.getId(), List.of())))
                .toList();
        return new QuizResponse(taskId, view, locked, task.getQuizVideoUrl());
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
