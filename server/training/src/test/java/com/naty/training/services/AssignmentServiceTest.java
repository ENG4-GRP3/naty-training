package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import com.naty.training.dto.AssigneeRequest;
import com.naty.training.dto.MyAssignmentResponse;
import com.naty.training.dto.TaskResponse;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.ForbiddenException;
import com.naty.training.models.Department;
import com.naty.training.models.Task;
import com.naty.training.models.TaskAssignment;
import com.naty.training.models.User;
import com.naty.training.repository.DepartmentRepository;
import com.naty.training.repository.QuizQuestionRepository;
import com.naty.training.repository.TaskAssignmentRepository;
import com.naty.training.repository.TaskRepository;
import com.naty.training.repository.UserRepository;

public class AssignmentServiceTest {

    @Mock
    private TaskRepository taskRepository;

    @Mock
    private TaskAssignmentRepository assignmentRepository;

    @Mock
    private QuizQuestionRepository questionRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private DepartmentRepository departmentRepository;

    @Mock
    private CurrentUserService currentUser;

    @InjectMocks
    private AssignmentService service;

    private Department suporte;
    private Task task;

    @BeforeEach
    public void setup() {
        MockitoAnnotations.openMocks(this);

        suporte = new Department(UUID.randomUUID(), "Suporte", "pendente");

        task = new Task();
        task.setId(UUID.randomUUID());
        task.setName("Treinamento");
        task.setStatus("pendente");

        when(taskRepository.save(any(Task.class))).thenAnswer(invocation -> invocation.getArgument(0));
        when(taskRepository.findById(task.getId())).thenReturn(Optional.of(task));
    }

    private static User person(String name, String active, Department... queues) {
        User person = new User();
        person.setId(UUID.randomUUID());
        person.setName(name);
        person.setActive(active);
        person.setDepartments(new HashSet<>(Set.of(queues)));
        return person;
    }

    private TaskAssignment row(UUID personId, UUID departmentId, String status) {
        TaskAssignment row = new TaskAssignment(task.getId(), personId, departmentId);
        row.setId(UUID.randomUUID());
        row.setStatus(status);
        return row;
    }

    private void assignToQueue() {
        task.setAssigneeType(AssignmentService.TYPE_QUEUE);
        task.setAssigneeDepartmentId(suporte.getId());
    }

    private List<TaskAssignment> savedRows() {
        ArgumentCaptor<TaskAssignment> saved = ArgumentCaptor.forClass(TaskAssignment.class);
        verify(assignmentRepository, atLeast(0)).save(saved.capture());
        return saved.getAllValues();
    }

    @Test
    @DisplayName("A queue task reaches every active member, once each, through the queue")
    public void testSyncQueueTask() {
        User ana = person("Ana", "ativo", suporte);
        User bia = person("Bia", "inativo", suporte);
        User caio = person("Caio", "ativo", suporte);
        assignToQueue();
        when(userRepository.findByDepartmentId(suporte.getId())).thenReturn(List.of(ana, bia, caio));

        service.syncTask(task);

        List<TaskAssignment> rows = savedRows();
        assertEquals(Set.of(ana.getId(), caio.getId()),
                Set.copyOf(rows.stream().map(TaskAssignment::getPersonId).toList()));
        rows.forEach(r -> assertEquals(suporte.getId(), r.getDepartmentId()));
        rows.forEach(r -> assertEquals(TaskAssignment.PENDING, r.getStatus()));
    }

    @Test
    @DisplayName("A task assigned to a person reaches only them, directly")
    public void testSyncUserTask() {
        UUID personId = UUID.randomUUID();
        task.setAssigneeType(AssignmentService.TYPE_USER);
        task.setAssigneePersonId(personId);

        service.syncTask(task);

        List<TaskAssignment> rows = savedRows();
        assertEquals(1, rows.size());
        assertEquals(personId, rows.get(0).getPersonId());
        assertNull(rows.get(0).getDepartmentId());
    }

    @Test
    @DisplayName("Reassigning drops unfinished rows, keeps those who passed, and adds no duplicates")
    public void testSyncAfterReassignment() {
        User ana = person("Ana", "ativo", suporte);
        UUID gone = UUID.randomUUID();
        UUID passed = UUID.randomUUID();
        TaskAssignment anaRow = row(ana.getId(), suporte.getId(), TaskAssignment.IN_PROGRESS);
        TaskAssignment goneRow = row(gone, UUID.randomUUID(), TaskAssignment.PENDING);
        TaskAssignment passedRow = row(passed, UUID.randomUUID(), TaskAssignment.COMPLETED);
        assignToQueue();
        when(userRepository.findByDepartmentId(suporte.getId())).thenReturn(List.of(ana));
        when(assignmentRepository.findByTaskId(task.getId())).thenReturn(List.of(anaRow, goneRow, passedRow));

        service.syncTask(task);

        verify(assignmentRepository).delete(goneRow);
        verify(assignmentRepository, never()).delete(passedRow);
        verify(assignmentRepository, never()).delete(anaRow);
        assertTrue(savedRows().isEmpty());
    }

    @Test
    @DisplayName("Unassigning a task drops everyone who hadn't passed yet")
    public void testSyncUnassigned() {
        TaskAssignment pending = row(UUID.randomUUID(), null, TaskAssignment.PENDING);
        TaskAssignment passed = row(UUID.randomUUID(), null, TaskAssignment.COMPLETED);
        when(assignmentRepository.findByTaskId(task.getId())).thenReturn(List.of(pending, passed));

        service.syncTask(task);

        verify(assignmentRepository).delete(pending);
        verify(assignmentRepository, never()).delete(passed);
    }

    @Test
    @DisplayName("Joining a queue brings its open tasks, and only those")
    public void testSyncPersonJoinedQueue() {
        User ana = person("Ana", "ativo", suporte);
        assignToQueue();
        Task finished = new Task();
        finished.setId(UUID.randomUUID());
        finished.setStatus("concluido");
        finished.setAssigneeType(AssignmentService.TYPE_QUEUE);
        finished.setAssigneeDepartmentId(suporte.getId());
        when(taskRepository.findByAssigneeTypeAndAssigneeDepartmentIdIn(eq(AssignmentService.TYPE_QUEUE), any()))
                .thenReturn(List.of(task, finished));
        when(assignmentRepository.findByTaskIdAndPersonId(any(), any())).thenReturn(Optional.empty());

        service.syncPerson(ana);

        List<TaskAssignment> rows = savedRows();
        assertEquals(1, rows.size());
        assertEquals(task.getId(), rows.get(0).getTaskId());
        assertEquals(suporte.getId(), rows.get(0).getDepartmentId());
    }

    @Test
    @DisplayName("Leaving a queue drops unfinished work from it, but keeps direct and passed work")
    public void testSyncPersonLeftQueue() {
        User ana = person("Ana", "ativo");
        TaskAssignment fromQueue = row(ana.getId(), suporte.getId(), TaskAssignment.IN_PROGRESS);
        TaskAssignment direct = row(ana.getId(), null, TaskAssignment.PENDING);
        TaskAssignment passed = row(ana.getId(), suporte.getId(), TaskAssignment.COMPLETED);
        when(assignmentRepository.findByPersonId(ana.getId())).thenReturn(List.of(fromQueue, direct, passed));

        service.syncPerson(ana);

        verify(assignmentRepository).delete(fromQueue);
        verify(assignmentRepository, never()).delete(direct);
        verify(assignmentRepository, never()).delete(passed);
    }

    @Test
    @DisplayName("Once everyone it reaches has passed, the task is completed")
    public void testRefreshCompletesTask() {
        when(questionRepository.existsByTaskId(task.getId())).thenReturn(true);
        TaskAssignment a = row(UUID.randomUUID(), null, TaskAssignment.COMPLETED);
        TaskAssignment b = row(UUID.randomUUID(), null, TaskAssignment.COMPLETED);
        when(assignmentRepository.findByTaskId(task.getId())).thenReturn(List.of(a, b));

        service.refreshTaskStatus(task);

        assertEquals("concluido", task.getStatus());
        verify(taskRepository).save(task);
    }

    @Test
    @DisplayName("The first attempt moves a waiting task into training")
    public void testRefreshStartsTraining() {
        task.setStatus("agendado");
        when(questionRepository.existsByTaskId(task.getId())).thenReturn(true);
        TaskAssignment tried = row(UUID.randomUUID(), null, TaskAssignment.IN_PROGRESS);
        tried.setAttempts(1);
        TaskAssignment waiting = row(UUID.randomUUID(), null, TaskAssignment.PENDING);
        when(assignmentRepository.findByTaskId(task.getId())).thenReturn(List.of(tried, waiting));

        service.refreshTaskStatus(task);

        assertEquals("em treinamento", task.getStatus());
    }

    @Test
    @DisplayName("Without attempts, or for a cancelled task, nothing moves")
    public void testRefreshLeavesTaskAlone() {
        when(questionRepository.existsByTaskId(task.getId())).thenReturn(true);
        when(assignmentRepository.findByTaskId(task.getId()))
                .thenReturn(List.of(row(UUID.randomUUID(), null, TaskAssignment.PENDING)));

        service.refreshTaskStatus(task);
        assertEquals("pendente", task.getStatus());

        task.setStatus("cancelado");
        when(assignmentRepository.findByTaskId(task.getId()))
                .thenReturn(List.of(row(UUID.randomUUID(), null, TaskAssignment.COMPLETED)));
        service.refreshTaskStatus(task);
        assertEquals("cancelado", task.getStatus());

        verify(taskRepository, never()).save(any());
    }

    @Test
    @DisplayName("A task without a quiz is never moved by assignments")
    public void testRefreshWithoutQuiz() {
        when(questionRepository.existsByTaskId(task.getId())).thenReturn(false);
        when(assignmentRepository.findByTaskId(task.getId()))
                .thenReturn(List.of(row(UUID.randomUUID(), null, TaskAssignment.COMPLETED)));

        service.refreshTaskStatus(task);

        assertEquals("pendente", task.getStatus());
    }

    @Test
    @DisplayName("Assigning needs a target of the right kind")
    public void testApplyAssigneeValidation() {
        assertThrows(BusinessException.class,
                () -> service.applyAssignee(task, new AssigneeRequest("USER", null, null)));
        assertThrows(BusinessException.class,
                () -> service.applyAssignee(task, new AssigneeRequest("QUEUE", null, null)));
        assertThrows(BusinessException.class,
                () -> service.applyAssignee(task, new AssigneeRequest("EMPRESA", null, null)));

        UUID unknown = UUID.randomUUID();
        when(departmentRepository.findById(unknown)).thenReturn(Optional.empty());
        assertThrows(BusinessException.class,
                () -> service.applyAssignee(task, new AssigneeRequest("QUEUE", null, unknown)));
    }

    @Test
    @DisplayName("Assigning sets one target and clears the other, keeping its name; no type unassigns")
    public void testApplyAssignee() {
        User maria = person("Maria", "ativo");
        when(userRepository.findById(maria.getId())).thenReturn(Optional.of(maria));
        when(departmentRepository.findById(suporte.getId())).thenReturn(Optional.of(suporte));

        service.applyAssignee(task, new AssigneeRequest("user", maria.getId(), suporte.getId()));
        assertEquals("USER", task.getAssigneeType());
        assertEquals(maria.getId(), task.getAssigneePersonId());
        assertNull(task.getAssigneeDepartmentId());
        assertEquals("Maria", task.getAssigneeName());

        service.applyAssignee(task, new AssigneeRequest("QUEUE", null, suporte.getId()));
        assertEquals("QUEUE", task.getAssigneeType());
        assertNull(task.getAssigneePersonId());
        assertEquals("Suporte", task.getAssigneeName());

        service.applyAssignee(task, new AssigneeRequest(null, null, null));
        assertNull(task.getAssigneeType());
        assertNull(task.getAssigneeDepartmentId());
        assertNull(task.getAssigneeName());
    }

    @Test
    @DisplayName("Only an admin can reassign a task")
    public void testAssignNeedsAdmin() {
        when(currentUser.requireAdmin()).thenThrow(new ForbiddenException("Apenas administradores podem fazer isso."));

        assertThrows(ForbiddenException.class,
                () -> service.assign(task.getId(), new AssigneeRequest("QUEUE", null, suporte.getId())));
        verify(taskRepository, never()).save(any());
    }

    @Test
    @DisplayName("The progress summary counts everyone, those who passed and those trying")
    public void testProgressOf() {
        UUID other = UUID.randomUUID();
        List<Object[]> counts = new ArrayList<>();
        counts.add(new Object[] { task.getId(), TaskAssignment.COMPLETED, 2L });
        counts.add(new Object[] { task.getId(), TaskAssignment.IN_PROGRESS, 1L });
        counts.add(new Object[] { task.getId(), TaskAssignment.PENDING, 3L });
        counts.add(new Object[] { other, TaskAssignment.PENDING, 1L });
        when(assignmentRepository.countByTaskIdsAndStatus(any())).thenReturn(counts);

        Map<UUID, TaskResponse.Progress> progress = service.progressOf(List.of(task.getId(), other));

        assertEquals(new TaskResponse.Progress(6, 2, 1), progress.get(task.getId()));
        assertEquals(new TaskResponse.Progress(1, 0, 0), progress.get(other));
    }

    @Test
    @DisplayName("My tasks leave out cancelled ones and list unfinished work first")
    public void testMine() {
        User me = person("Ana", "ativo");
        when(currentUser.person()).thenReturn(me);

        Task cancelled = new Task();
        cancelled.setId(UUID.randomUUID());
        cancelled.setStatus("cancelado");
        Task other = new Task();
        other.setId(UUID.randomUUID());
        other.setName("Outro");
        other.setStatus("pendente");

        TaskAssignment done = row(me.getId(), null, TaskAssignment.COMPLETED);
        done.setCreatedAt(LocalDateTime.now());
        TaskAssignment open = new TaskAssignment(other.getId(), me.getId(), null);
        open.setId(UUID.randomUUID());
        open.setCreatedAt(LocalDateTime.now().minusDays(1));
        TaskAssignment dropped = new TaskAssignment(cancelled.getId(), me.getId(), null);
        dropped.setId(UUID.randomUUID());

        when(assignmentRepository.findByPersonId(me.getId())).thenReturn(List.of(done, open, dropped));
        when(taskRepository.findAllById(any())).thenReturn(List.of(task, other, cancelled));

        List<MyAssignmentResponse> mine = service.mine();

        assertEquals(List.of(open.getId(), done.getId()), mine.stream().map(MyAssignmentResponse::id).toList());
    }
}
