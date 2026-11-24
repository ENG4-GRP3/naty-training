package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import com.naty.training.dto.AssignmentQuizResponse;
import com.naty.training.dto.QuizAttemptRequest;
import com.naty.training.dto.QuizAttemptResponse;
import com.naty.training.dto.QuizRequest;
import com.naty.training.dto.QuizResponse;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ConflictException;
import com.naty.training.exception.ForbiddenException;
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

public class QuizServiceTest {

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private QuizQuestionRepository questionRepository;

    @Mock
    private QuizOptionRepository optionRepository;

    @Mock
    private TaskAssignmentRepository assignmentRepository;

    @Mock
    private QuizAttemptRepository attemptRepository;

    @Mock
    private QuizAttemptAnswerRepository answerRepository;

    @Mock
    private AssignmentService assignmentService;

    @Mock
    private CurrentUserService currentUser;

    @InjectMocks
    private QuizService service;

    private Task task;
    private User me;
    private TaskAssignment assignment;

    /** Each question's options; the first one is the correct one. */
    private final List<QuizQuestion> questions = new ArrayList<>();
    private final List<QuizOption> options = new ArrayList<>();

    @BeforeEach
    public void setup() {
        MockitoAnnotations.openMocks(this);

        task = new Task();
        task.setId(UUID.randomUUID());
        task.setName("Treinamento de cadastro");
        task.setStatus("pendente");

        me = new User();
        me.setId(UUID.randomUUID());
        me.setName("Maria");

        assignment = new TaskAssignment(task.getId(), me.getId(), null);
        assignment.setId(UUID.randomUUID());

        when(currentUser.person()).thenReturn(me);
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
        when(assignmentRepository.findById(assignment.getId())).thenReturn(Optional.of(assignment));
        when(questionRepository.findByTaskIdOrderBySortOrderAsc(task.getId())).thenReturn(questions);
        when(optionRepository.findByQuestionIdInOrderBySortOrderAsc(any())).thenReturn(options);
        when(attemptRepository.save(any(QuizAttempt.class))).thenAnswer(invocation -> {
            QuizAttempt attempt = invocation.getArgument(0);
            attempt.setId(UUID.randomUUID());
            return attempt;
        });
    }

    private void quizOf(int size) {
        for (int i = 0; i < size; i++) {
            QuizQuestion question = new QuizQuestion(task.getId(), i, "Pergunta " + (i + 1));
            question.setId(UUID.randomUUID());
            questions.add(question);
            for (int j = 0; j < 2; j++) {
                QuizOption option = new QuizOption(question.getId(), j, "Alternativa " + j, j == 0);
                option.setId(UUID.randomUUID());
                options.add(option);
            }
        }
    }

    private QuizOption correctOf(QuizQuestion question) {
        return options.stream().filter(o -> o.getQuestionId().equals(question.getId()) && o.isCorrect())
                .findFirst().orElseThrow();
    }

    private QuizOption wrongOf(QuizQuestion question) {
        return options.stream().filter(o -> o.getQuestionId().equals(question.getId()) && !o.isCorrect())
                .findFirst().orElseThrow();
    }

    /** Answers the first [right] questions correctly and the rest wrongly. */
    private QuizAttemptRequest answering(int right) {
        List<QuizAttemptRequest.Answer> answers = new ArrayList<>();
        for (int i = 0; i < questions.size(); i++) {
            QuizQuestion question = questions.get(i);
            QuizOption chosen = i < right ? correctOf(question) : wrongOf(question);
            answers.add(new QuizAttemptRequest.Answer(question.getId(), chosen.getId()));
        }
        return new QuizAttemptRequest(answers);
    }

    private static QuizRequest.Question question(String statement, QuizRequest.Option... options) {
        return new QuizRequest.Question(statement, List.of(options));
    }

    private static QuizRequest.Option option(String text, boolean correct) {
        return new QuizRequest.Option(text, correct);
    }

    @Test
    @DisplayName("Passing means strictly over 70%")
    public void testPassRule() {
        assertFalse(QuizService.passes(7, 10));
        assertTrue(QuizService.passes(8, 10));
        assertTrue(QuizService.passes(3, 4));
        assertFalse(QuizService.passes(2, 3));
        assertFalse(QuizService.passes(0, 0));
        assertEquals(66, QuizService.percent(2, 3));
    }

    @Test
    @DisplayName("7 of 10 fails: the attempt is recorded and the person is in progress")
    public void testSubmitSevenOfTenFails() {
        quizOf(10);

        QuizAttemptResponse result = service.submit(assignment.getId(), answering(7));

        assertFalse(result.passed());
        assertEquals(7, result.correct());
        assertEquals(10, result.total());
        assertEquals(70, result.score());
        assertEquals(TaskAssignment.IN_PROGRESS, result.assignmentStatus());
        assertEquals(1, assignment.getAttempts());
        assertEquals(70, assignment.getBestScore());
        assertNull(assignment.getCompletedAt());
        verify(assignmentRepository).save(assignment);
        verify(assignmentService).refreshTaskStatus(task);
    }

    @Test
    @DisplayName("3 of 4 passes and completes the person's assignment")
    public void testSubmitThreeOfFourPasses() {
        quizOf(4);

        QuizAttemptResponse result = service.submit(assignment.getId(), answering(3));

        assertTrue(result.passed());
        assertEquals(75, result.score());
        assertEquals(TaskAssignment.COMPLETED, assignment.getStatus());
        assertNotNull(assignment.getCompletedAt());
        assertEquals(4, result.results().size());
        assertFalse(result.results().get(3).correct());
    }

    @Test
    @DisplayName("The attempt and every chosen option are stored as proof")
    @SuppressWarnings("unchecked")
    public void testSubmitStoresAttemptAndAnswers() {
        quizOf(2);

        service.submit(assignment.getId(), answering(1));

        ArgumentCaptor<QuizAttempt> attempt = ArgumentCaptor.forClass(QuizAttempt.class);
        verify(attemptRepository).save(attempt.capture());
        assertEquals(task.getId(), attempt.getValue().getTaskId());
        assertEquals(me.getId(), attempt.getValue().getPersonId());
        assertEquals(1, attempt.getValue().getCorrectCount());
        assertEquals(50, attempt.getValue().getScore());

        ArgumentCaptor<List<QuizAttemptAnswer>> answers = ArgumentCaptor.forClass(List.class);
        verify(answerRepository).saveAll(answers.capture());
        assertEquals(2, answers.getValue().size());
        assertTrue(answers.getValue().get(0).isCorrect());
        assertFalse(answers.getValue().get(1).isCorrect());
        assertEquals(attempt.getValue().getId(), answers.getValue().get(0).getAttemptId());
    }

    @Test
    @DisplayName("A worse retry keeps the best score")
    public void testSubmitKeepsBestScore() {
        quizOf(2);
        assignment.setAttempts(1);
        assignment.setBestScore(50);
        assignment.setStatus(TaskAssignment.IN_PROGRESS);

        service.submit(assignment.getId(), answering(0));

        assertEquals(2, assignment.getAttempts());
        assertEquals(50, assignment.getBestScore());
    }

    @Test
    @DisplayName("Every question has to be answered")
    public void testSubmitMissingAnswer() {
        quizOf(3);
        QuizAttemptRequest partial = new QuizAttemptRequest(answering(3).answers().subList(0, 2));

        assertThrows(BusinessException.class, () -> service.submit(assignment.getId(), partial));
        verify(attemptRepository, never()).save(any());
    }

    @Test
    @DisplayName("An option that belongs to another question is rejected")
    public void testSubmitForeignOption() {
        quizOf(2);
        QuizAttemptRequest swapped = new QuizAttemptRequest(List.of(
                new QuizAttemptRequest.Answer(questions.get(0).getId(), correctOf(questions.get(1)).getId()),
                new QuizAttemptRequest.Answer(questions.get(1).getId(), correctOf(questions.get(1)).getId())));

        assertThrows(BusinessException.class, () -> service.submit(assignment.getId(), swapped));
        verify(attemptRepository, never()).save(any());
    }

    @Test
    @DisplayName("Two answers to the same question are rejected")
    public void testSubmitDuplicateAnswer() {
        quizOf(1);
        QuizQuestion only = questions.get(0);
        QuizAttemptRequest twice = new QuizAttemptRequest(List.of(
                new QuizAttemptRequest.Answer(only.getId(), correctOf(only).getId()),
                new QuizAttemptRequest.Answer(only.getId(), wrongOf(only).getId())));

        assertThrows(BusinessException.class, () -> service.submit(assignment.getId(), twice));
    }

    @Test
    @DisplayName("Answering someone else's assignment is a 403")
    public void testSubmitSomeoneElsesAssignment() {
        quizOf(1);
        assignment.setPersonId(UUID.randomUUID());

        assertThrows(ForbiddenException.class, () -> service.submit(assignment.getId(), answering(1)));
        verify(attemptRepository, never()).save(any());
    }

    @Test
    @DisplayName("Once passed, further attempts are a 409")
    public void testSubmitAfterPassing() {
        quizOf(1);
        assignment.setStatus(TaskAssignment.COMPLETED);

        assertThrows(ConflictException.class, () -> service.submit(assignment.getId(), answering(1)));
    }

    @Test
    @DisplayName("A cancelled task can't be answered")
    public void testSubmitCancelledTask() {
        quizOf(1);
        task.setStatus("cancelado");

        assertThrows(BusinessException.class, () -> service.submit(assignment.getId(), answering(1)));
    }

    @Test
    @DisplayName("The quiz shown to the person answering it has no correct flags")
    public void testQuizForHidesAnswers() {
        quizOf(2);

        AssignmentQuizResponse quiz = service.quizFor(assignment.getId());

        assertEquals(2, quiz.questions().size());
        assertEquals(QuizService.PASS_PERCENT, quiz.passPercent());
        quiz.questions().forEach(q -> q.options().forEach(o -> assertNull(o.correct())));
    }

    @Test
    @DisplayName("Someone else's quiz can't be opened")
    public void testQuizForSomeoneElse() {
        assignment.setPersonId(UUID.randomUUID());

        assertThrows(ForbiddenException.class, () -> service.quizFor(assignment.getId()));
    }

    @Test
    @DisplayName("A quiz someone answered can no longer change")
    public void testReplaceLockedQuiz() {
        when(assignmentRepository.existsByTaskIdAndAttemptsGreaterThan(eq(task.getId()), anyInt())).thenReturn(true);
        QuizRequest request = new QuizRequest(List.of(question("P", option("a", true), option("b", false))));

        assertThrows(ConflictException.class, () -> service.replaceQuiz(task.getId(), request));
        verify(questionRepository, never()).deleteByTaskId(any());
    }

    @Test
    @DisplayName("Only an admin can write a quiz")
    public void testReplaceQuizNeedsAdmin() {
        when(currentUser.requireAdmin()).thenThrow(new ForbiddenException("Apenas administradores podem fazer isso."));

        assertThrows(ForbiddenException.class, () -> service.replaceQuiz(task.getId(), new QuizRequest(List.of())));
        verify(questionRepository, never()).deleteByTaskId(any());
    }

    @Test
    @DisplayName("Replacing a quiz drops the old one and saves the new one in order")
    public void testReplaceQuiz() {
        when(questionRepository.save(any(QuizQuestion.class))).thenAnswer(invocation -> {
            QuizQuestion question = invocation.getArgument(0);
            question.setId(UUID.randomUUID());
            return question;
        });
        QuizRequest request = new QuizRequest(List.of(
                question("  Primeira  ", option("a", true), option("b", false)),
                question("Segunda", option("a", false), option("b", true), option("c", false))));

        service.replaceQuiz(task.getId(), request);

        verify(questionRepository).deleteByTaskId(task.getId());
        ArgumentCaptor<QuizQuestion> saved = ArgumentCaptor.forClass(QuizQuestion.class);
        verify(questionRepository, times(2)).save(saved.capture());
        assertEquals("Primeira", saved.getAllValues().get(0).getStatement());
        assertEquals(1, saved.getAllValues().get(1).getSortOrder());
        verify(optionRepository, times(2)).saveAll(any());
    }

    @Test
    @DisplayName("An empty quiz is valid: it means no quiz")
    public void testValidateEmpty() {
        assertDoesNotThrow(() -> service.validate(new QuizRequest(List.of())));
    }

    @Test
    @DisplayName("Each question needs a statement, two options and exactly one correct")
    public void testValidateRules() {
        assertThrows(BusinessException.class, () -> service.validate(null));
        assertThrows(BusinessException.class, () -> service.validate(
                new QuizRequest(List.of(question(" ", option("a", true), option("b", false))))));
        assertThrows(BusinessException.class, () -> service.validate(
                new QuizRequest(List.of(question("P", option("a", true))))));
        assertThrows(BusinessException.class, () -> service.validate(
                new QuizRequest(List.of(question("P", option("a", false), option("b", false))))));
        assertThrows(BusinessException.class, () -> service.validate(
                new QuizRequest(List.of(question("P", option("a", true), option("b", true))))));
        assertThrows(BusinessException.class, () -> service.validate(
                new QuizRequest(List.of(question("P", option("a", true), option("", false))))));
    }

    @Test
    @DisplayName("Messages say which question is wrong")
    public void testValidateNamesTheQuestion() {
        QuizRequest request = new QuizRequest(List.of(
                question("P1", option("a", true), option("b", false)),
                question("P2", option("a", false), option("b", false))));

        BusinessException error = assertThrows(BusinessException.class, () -> service.validate(request));

        assertEquals("Marque exatamente uma alternativa correta na pergunta 2.", error.getMessage());
    }

    private static final String VIDEO = "https://www.youtube.com/watch?v=aqz-KE-bpKQ";

    private void savingQuestions() {
        when(questionRepository.save(any(QuizQuestion.class))).thenAnswer(invocation -> {
            QuizQuestion question = invocation.getArgument(0);
            question.setId(UUID.randomUUID());
            return question;
        });
    }

    private static QuizRequest oneQuestionWith(String videoUrl) {
        return new QuizRequest(List.of(question("P", option("a", true), option("b", false))), videoUrl);
    }

    @Test
    @DisplayName("Replacing a quiz stores its video as the canonical link")
    public void testReplaceStoresVideo() {
        savingQuestions();

        QuizResponse response = service.replaceQuiz(task.getId(), oneQuestionWith("  youtu.be/aqz-KE-bpKQ?t=30 "));

        assertEquals(VIDEO, task.getQuizVideoUrl());
        assertEquals(VIDEO, response.videoUrl());
        verify(taskRepository).save(task);
    }

    @Test
    @DisplayName("Removing the quiz removes its video")
    public void testReplaceEmptyClearsVideo() {
        task.setQuizVideoUrl(VIDEO);

        service.replaceQuiz(task.getId(), new QuizRequest(List.of()));

        assertNull(task.getQuizVideoUrl());
        verify(taskRepository).save(task);
    }

    @Test
    @DisplayName("The same video in another form isn't saved again")
    public void testReplaceSameVideo() {
        savingQuestions();
        task.setQuizVideoUrl(VIDEO);

        service.replaceQuiz(task.getId(), oneQuestionWith("https://m.youtube.com/watch?v=aqz-KE-bpKQ&t=5s"));

        assertEquals(VIDEO, task.getQuizVideoUrl());
        verify(taskRepository, never()).save(any());
    }

    @Test
    @DisplayName("A quiz someone answered keeps its video")
    public void testReplaceLockedKeepsVideo() {
        task.setQuizVideoUrl(VIDEO);
        when(assignmentRepository.existsByTaskIdAndAttemptsGreaterThan(eq(task.getId()), anyInt())).thenReturn(true);

        assertThrows(ConflictException.class, () -> service.replaceQuiz(task.getId(), oneQuestionWith(null)));
        assertEquals(VIDEO, task.getQuizVideoUrl());
        verify(taskRepository, never()).save(any());
    }

    @Test
    @DisplayName("A video link must be a YouTube video")
    public void testValidateInvalidVideo() {
        BusinessException error = assertThrows(BusinessException.class,
                () -> service.validate(oneQuestionWith("https://vimeo.com/76979871")));

        assertEquals("Informe um link válido do YouTube.", error.getMessage());
    }

    @Test
    @DisplayName("A video needs at least one question")
    public void testValidateVideoWithoutQuestions() {
        BusinessException error = assertThrows(BusinessException.class,
                () -> service.validate(new QuizRequest(List.of(), VIDEO)));

        assertEquals("Adicione pelo menos uma pergunta para incluir um vídeo.", error.getMessage());
    }

    @Test
    @DisplayName("A blank video link means no video")
    public void testValidateBlankVideo() {
        assertDoesNotThrow(() -> service.validate(oneQuestionWith("  ")));
        assertNull(service.videoUrlFor(oneQuestionWith("  ")));
    }

    @Test
    @DisplayName("Both the author and the person answering get the video")
    public void testViewsCarryVideo() {
        quizOf(1);
        task.setQuizVideoUrl(VIDEO);

        assertEquals(VIDEO, service.getQuiz(task.getId()).videoUrl());
        assertEquals(VIDEO, service.quizFor(assignment.getId()).videoUrl());
    }
}
