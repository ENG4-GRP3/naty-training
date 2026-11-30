package com.naty.training.services;

import com.naty.training.dto.AssigneeRequest;
import com.naty.training.dto.QuizRequest;
import com.naty.training.dto.TaskRequest;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.exception.ForbiddenException;
import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.models.Business;
import com.naty.training.models.Task;
import com.naty.training.repository.BusinessRepository;
import com.naty.training.repository.TaskRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

public class TaskServiceTest {

    @Mock
    private TaskRepository repository;

    @Mock
    private BusinessRepository businessRepository;

    @Mock
    private AssignmentService assignmentService;

    @Mock
    private QuizService quizService;

    @Mock
    private CurrentUserService currentUser;

    @Mock
    private TaskAccessService access;

    @InjectMocks
    private TaskService service;

    private Task testTask;
    private Business testBusiness;
    private UUID testUuid;
    private UUID businessUuid;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.initMocks(this);

        // As for ADMIN and SUPERVISOR; the USER cases below override it
        when(access.visible(any())).thenAnswer(invocation -> invocation.getArgument(0));

        // Initialize test data
        testUuid = UUID.randomUUID();
        businessUuid = UUID.randomUUID();

        testBusiness = new Business();
        testBusiness.setId(businessUuid);
        testBusiness.setName("Test Business");

        testTask = new Task();
        testTask.setId(testUuid);
        testTask.setName("Test Task");
        testTask.setResponsible("Joao");
        testTask.setBusiness(testBusiness);
        testTask.setStep("Step 1");
        testTask.setDepartment("Department 1");
        testTask.setCreatedAt(LocalDateTime.now());
        testTask.setStatus("pendente");
    }

    @Test
    public void testCreateTaskSuccess() {
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null);

        Task newTask = new Task();
        newTask.setName("New Task");
        newTask.setResponsible("Joabe");
        newTask.setBusiness(testBusiness);
        newTask.setStep("Step 1");
        newTask.setDepartment("HR");
        newTask.setStatus("pendente");

        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenReturn(newTask);

        Task createdTask = service.createTask(request);

        assertNotNull(createdTask);
        assertEquals("New Task", createdTask.getName());
        assertEquals("Joabe", createdTask.getResponsible());
    }

    private static QuizRequest oneQuestionQuiz() {
        return new QuizRequest(List.of(new QuizRequest.Question("Onde fica o cadastro?",
                List.of(new QuizRequest.Option("No menu", true), new QuizRequest.Option("Na busca", false)))));
    }

    @Test
    @DisplayName("A plain task needs no admin and touches neither quiz nor assignments")
    public void testCreatePlainTaskSkipsQuizAndAssignment() {
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null);
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenAnswer(invocation -> invocation.getArgument(0));

        service.createTask(request);

        verify(currentUser, never()).requireAdmin();
        verifyNoInteractions(quizService, assignmentService);
    }

    @Test
    @DisplayName("Creating a task with a quiz or an assignee is for admins only")
    public void testCreateTaskWithQuizNeedsAdmin() {
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null,
                null, oneQuestionQuiz());
        when(currentUser.requireAdmin()).thenThrow(new ForbiddenException("Apenas administradores podem fazer isso."));

        assertThrows(ForbiddenException.class, () -> service.createTask(request));
        verify(repository, never()).save(any(Task.class));
    }

    @Test
    @DisplayName("The quiz is checked before the task is saved, then written and the assignees synced")
    public void testCreateTaskWithQuizAndAssignee() {
        AssigneeRequest assignee = new AssigneeRequest("QUEUE", null, UUID.randomUUID());
        QuizRequest quiz = oneQuestionQuiz();
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null,
                assignee, quiz);
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenAnswer(invocation -> {
            Task task = invocation.getArgument(0);
            task.setId(testUuid);
            return task;
        });

        Task created = service.createTask(request);

        var order = inOrder(currentUser, assignmentService, quizService, repository);
        order.verify(currentUser).requireAdmin();
        order.verify(assignmentService).applyAssignee(any(Task.class), eq(assignee));
        order.verify(quizService).validate(quiz);
        order.verify(repository).save(any(Task.class));
        order.verify(quizService).writeQuiz(testUuid, quiz);
        order.verify(assignmentService).syncTask(created);
    }

    @Test
    @DisplayName("An invalid quiz leaves no task behind")
    public void testCreateTaskWithInvalidQuiz() {
        QuizRequest quiz = oneQuestionQuiz();
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null,
                null, quiz);
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        doThrow(new BusinessException("Escreva o enunciado da pergunta 1.")).when(quizService).validate(quiz);

        assertThrows(BusinessException.class, () -> service.createTask(request));
        verify(repository, never()).save(any(Task.class));
    }

    @Test
    @DisplayName("Updating a task never touches its assignee")
    public void testUpdateTaskKeepsAssignee() {
        UUID personId = UUID.randomUUID();
        testTask.setAssigneeType("USER");
        testTask.setAssigneePersonId(personId);
        TaskRequest request = new TaskRequest("Updated Task", "Henrique", businessUuid, "Step 2", "HR", "pendente",
                null);
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenAnswer(invocation -> invocation.getArgument(0));

        Task result = service.updateTask(testUuid, request);

        assertEquals("USER", result.getAssigneeType());
        assertEquals(personId, result.getAssigneePersonId());
    }

    private static final String VIDEO = "https://www.youtube.com/watch?v=aqz-KE-bpKQ";

    @Test
    @DisplayName("A quiz's video is on the task when it is first saved")
    public void testCreateTaskWithVideo() {
        QuizRequest quiz = new QuizRequest(oneQuestionQuiz().questions(), "youtu.be/aqz-KE-bpKQ");
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null,
                null, quiz);
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(quizService.videoUrlFor(quiz)).thenReturn(VIDEO);
        String[] videoWhenSaved = new String[1];
        when(repository.save(any(Task.class))).thenAnswer(invocation -> {
            Task task = invocation.getArgument(0);
            videoWhenSaved[0] = task.getQuizVideoUrl();
            task.setId(testUuid);
            return task;
        });

        service.createTask(request);

        assertEquals(VIDEO, videoWhenSaved[0]);
        verify(repository, times(1)).save(any(Task.class));
    }

    @Test
    @DisplayName("A video without questions is checked, so it is refused rather than dropped")
    public void testCreateTaskWithVideoOnly() {
        QuizRequest quiz = new QuizRequest(List.of(), VIDEO);
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null,
                null, quiz);
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        doThrow(new BusinessException("Adicione pelo menos uma pergunta para incluir um vídeo."))
                .when(quizService).validate(quiz);

        assertThrows(BusinessException.class, () -> service.createTask(request));
        verify(currentUser).requireAdmin();
        verify(repository, never()).save(any(Task.class));
    }

    @Test
    @DisplayName("Updating a task never touches its quiz video")
    public void testUpdateTaskKeepsVideo() {
        testTask.setQuizVideoUrl(VIDEO);
        TaskRequest request = new TaskRequest("Updated Task", "Henrique", businessUuid, "Step 2", "HR", "pendente",
                null);
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenAnswer(invocation -> invocation.getArgument(0));

        Task result = service.updateTask(testUuid, request);

        assertEquals(VIDEO, result.getQuizVideoUrl());
    }

    @Test
    public void testCreateTaskBusinessNotFound() {
        TaskRequest request = new TaskRequest("New Task", "Joabe", businessUuid, "Step 1", "HR", "pendente", null);

        when(businessRepository.findById(businessUuid)).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class, () -> service.createTask(request));
    }

    @Test
    public void testFindByIdSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));

        Task foundTask = service.findById(testUuid);

        assertNotNull(foundTask);
        assertEquals(testUuid, foundTask.getId());
        assertEquals("Test Task", foundTask.getName());
    }

    @Test
    public void testFindByIdNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(TaskNotFoundException.class, () -> {
            service.findById(nonExistentId);
        });
    }

    @Test
    public void testFindAllSuccess() {
        Task task2 = new Task();
        task2.setId(UUID.randomUUID());
        task2.setName("Another Task");
        task2.setResponsible("Pedro");
        task2.setBusiness(testBusiness);
        task2.setStep("Step 2");
        task2.setDepartment("IT");
        task2.setStatus("agendado");

        List<Task> taskList = Arrays.asList(testTask, task2);
        when(repository.findAll()).thenReturn(taskList);

        List<Task> allTasks = service.findAll();

        assertNotNull(allTasks);
        assertEquals(2, allTasks.size());
        assertEquals("Test Task", allTasks.get(0).getName());
        assertEquals("Another Task", allTasks.get(1).getName());
    }

    @Test
    public void testFindAllEmpty() {
        when(repository.findAll()).thenReturn(Collections.emptyList());

        List<Task> allTasks = service.findAll();

        assertNotNull(allTasks);
        assertTrue(allTasks.isEmpty());
    }

    @Test
    public void testFindByBusinessSuccess() {
        Task task2 = new Task();
        task2.setId(UUID.randomUUID());
        task2.setName("Business Task 2");
        task2.setBusiness(testBusiness);
        task2.setStatus("em treinamento");

        List<Task> businessTasks = Arrays.asList(testTask, task2);
        when(repository.findByBusinessId(businessUuid)).thenReturn(businessTasks);

        List<Task> result = service.findByBusiness(businessUuid);

        assertNotNull(result);
        assertEquals(2, result.size());
        assertTrue(result.stream().allMatch(t -> t.getBusiness().getId().equals(businessUuid)));
    }

    @Test
    public void testFindByBusinessEmpty() {
        UUID businessId = UUID.randomUUID();
        when(repository.findByBusinessId(businessId)).thenReturn(Collections.emptyList());

        List<Task> result = service.findByBusiness(businessId);

        assertNotNull(result);
        assertTrue(result.isEmpty());
    }

    @Test
    public void testUpdateTaskSuccess() {
        TaskRequest updatedData = new TaskRequest("Updated Task", "Henrique", businessUuid, "Step 2",
                "Updated Department", "concluido", LocalDateTime.now());

        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenReturn(testTask);

        Task result = service.updateTask(testUuid, updatedData);

        assertNotNull(result);
        assertEquals("Updated Task", result.getName());
    }

    @Test
    public void testUpdateTaskNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        TaskRequest updatedData = new TaskRequest("Updated Task", null, businessUuid, null, null, null, null);

        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(TaskNotFoundException.class, () -> {
            service.updateTask(nonExistentId, updatedData);
        });
    }

    @Test
    public void testDeleteTaskSuccess() {
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        doNothing().when(repository).delete(any(Task.class));

        service.deleteTask(testUuid);
    }

    @Test
    public void testDeleteTaskNotFound() {
        UUID nonExistentId = UUID.randomUUID();
        when(repository.findById(nonExistentId)).thenReturn(Optional.empty());

        assertThrows(TaskNotFoundException.class, () -> {
            service.deleteTask(nonExistentId);
        });
    }

    @Test
    public void testUpdateTaskWithCompleteAtTimestamp() {
        LocalDateTime completeTime = LocalDateTime.now();
        TaskRequest updatedData = new TaskRequest("Completed Task", "Vinycius", businessUuid, "Step 1",
                "Department 1", "concluido", completeTime);

        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(businessRepository.findById(businessUuid)).thenReturn(Optional.of(testBusiness));
        when(repository.save(any(Task.class))).thenReturn(testTask);

        Task result = service.updateTask(testUuid, updatedData);

        assertNotNull(result);
    }

    private static final ForbiddenException FORBIDDEN = new ForbiddenException("Sem acesso.");

    @Test
    @DisplayName("The lists hold only what the caller may see")
    public void testListsAreScoped() {
        Task hidden = new Task();
        hidden.setId(UUID.randomUUID());
        List<Task> stored = List.of(testTask, hidden);
        when(repository.findAll()).thenReturn(stored);
        when(repository.findByBusinessId(businessUuid)).thenReturn(stored);
        doReturn(List.of(testTask)).when(access).visible(stored);

        assertEquals(List.of(testTask), service.findAll());
        assertEquals(List.of(testTask), service.findByBusiness(businessUuid));
    }

    @Test
    @DisplayName("Someone else's task can be neither read nor changed")
    public void testOtherPeoplesTaskIsForbidden() {
        TaskRequest request = new TaskRequest("Hijacked", "maria", businessUuid, null, null, "concluido", null);
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        doThrow(FORBIDDEN).when(access).requireAccess(testTask);

        assertThrows(ForbiddenException.class, () -> service.findById(testUuid));
        assertThrows(ForbiddenException.class, () -> service.updateTask(testUuid, request));
        assertEquals("Test Task", testTask.getName());
        verify(repository, never()).save(any(Task.class));
    }

    @Test
    @DisplayName("A USER neither creates nor deletes tasks, not even their own")
    public void testCreateAndDeleteNeedPrivilege() {
        TaskRequest request = new TaskRequest("New Task", "maria", businessUuid, null, null, "pendente", null);
        when(repository.findById(testUuid)).thenReturn(Optional.of(testTask));
        when(currentUser.requirePrivileged()).thenThrow(FORBIDDEN);

        assertThrows(ForbiddenException.class, () -> service.createTask(request));
        assertThrows(ForbiddenException.class, () -> service.deleteTask(testUuid));
        verify(repository, never()).save(any(Task.class));
        verify(repository, never()).delete(any(Task.class));
    }
}
