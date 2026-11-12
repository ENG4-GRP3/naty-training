package com.naty.training.services;

import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.dto.AssigneeProgressResponse;
import com.naty.training.dto.AssigneeRequest;
import com.naty.training.dto.MyAssignmentResponse;
import com.naty.training.dto.TaskResponse;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.models.Business;
import com.naty.training.models.Department;
import com.naty.training.models.Task;
import com.naty.training.models.TaskAssignment;
import com.naty.training.models.User;
import com.naty.training.repository.DepartmentRepository;
import com.naty.training.repository.QuizQuestionRepository;
import com.naty.training.repository.TaskAssignmentRepository;
import com.naty.training.repository.TaskRepository;
import com.naty.training.repository.UserRepository;

/**
 * Who a task reaches, and how far each of them has got.
 *
 * <p>A task is assigned to one person or to a queue. Either way there is one
 * {@link TaskAssignment} row per person it reaches, holding their quiz progress. The
 * rows follow the assignee: reassigning the task, or someone joining or leaving a
 * queue, adds and removes rows. A row whose person already passed is never removed,
 * since it is the proof they were trained.
 *
 * <p>The task's own status follows the rows: it moves to {@code em treinamento} on
 * the first attempt, and to {@code concluido} once everyone it reaches has passed.
 */
@Service
public class AssignmentService {

    public static final String TYPE_USER = "USER";
    public static final String TYPE_QUEUE = "QUEUE";

    static final String TASK_PENDING = "pendente";
    static final String TASK_SCHEDULED = "agendado";
    static final String TASK_IN_TRAINING = "em treinamento";
    static final String TASK_DONE = "concluido";
    static final String TASK_CANCELLED = "cancelado";

    private static final String ACTIVE = "ativo";

    @Autowired
    private TaskRepository taskRepository;

    @Autowired
    private TaskAssignmentRepository assignmentRepository;

    @Autowired
    private QuizQuestionRepository questionRepository;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private DepartmentRepository departmentRepository;

    @Autowired
    private CurrentUserService currentUser;

    /**
     * Checks [request] and sets it as [task]'s assignee. The caller saves the task and
     * then calls {@link #syncTask}. A null request, or one without a type, unassigns.
     */
    public void applyAssignee(Task task, AssigneeRequest request) {
        String type = request == null || request.type() == null || request.type().isBlank()
                ? null
                : request.type().trim().toUpperCase(Locale.ROOT);

        if (type == null) {
            clearAssignee(task);
            return;
        }

        switch (type) {
            case TYPE_USER -> {
                if (request.personId() == null) {
                    throw new BusinessException("Selecione o usuário que vai receber a tarefa.");
                }
                User person = userRepository.findById(request.personId())
                        .orElseThrow(() -> new BusinessException("O usuário selecionado não existe mais."));
                task.setAssigneeType(TYPE_USER);
                task.setAssigneePersonId(person.getId());
                task.setAssigneeDepartmentId(null);
                task.setAssigneeName(person.getName());
            }
            case TYPE_QUEUE -> {
                if (request.departmentId() == null) {
                    throw new BusinessException("Selecione a fila que vai receber a tarefa.");
                }
                Department queue = departmentRepository.findById(request.departmentId())
                        .orElseThrow(() -> new BusinessException("A fila selecionada não existe mais."));
                task.setAssigneeType(TYPE_QUEUE);
                task.setAssigneePersonId(null);
                task.setAssigneeDepartmentId(queue.getId());
                task.setAssigneeName(queue.getName());
            }
            default -> throw new BusinessException("Tipo de atribuição inválido: " + request.type());
        }
    }

    /** {@code PUT /task/{id}/assignment}: reassigns a task. ADMIN only. */
    @Transactional
    public Task assign(UUID taskId, AssigneeRequest request) {
        currentUser.requireAdmin();
        Task task = taskRepository.findById(taskId).orElseThrow(() -> new TaskNotFoundException(taskId));
        applyAssignee(task, request);
        Task saved = taskRepository.save(task);
        syncTask(saved);
        refreshTaskStatus(saved);
        return saved;
    }

    /**
     * Makes [task]'s rows match its assignee: adds a row for everyone it now reaches,
     * and drops the unfinished rows of people it no longer reaches.
     */
    @Transactional
    public void syncTask(Task task) {
        Map<UUID, UUID> targets = targetsOf(task);
        Set<UUID> present = new HashSet<>();

        for (TaskAssignment row : assignmentRepository.findByTaskId(task.getId())) {
            if (targets.containsKey(row.getPersonId())) {
                present.add(row.getPersonId());
                UUID via = targets.get(row.getPersonId());
                if (!Objects.equals(via, row.getDepartmentId())) {
                    row.setDepartmentId(via);
                    assignmentRepository.save(row);
                }
            } else if (!row.isCompleted()) {
                assignmentRepository.delete(row);
            }
        }

        for (Map.Entry<UUID, UUID> target : targets.entrySet()) {
            if (!present.contains(target.getKey())) {
                assignmentRepository.save(new TaskAssignment(task.getId(), target.getKey(), target.getValue()));
            }
        }
    }

    /**
     * After [person]'s queues changed: the open tasks of a queue they joined now reach
     * them, and unfinished work from a queue they left is dropped.
     */
    @Transactional
    public void syncPerson(User person) {
        Set<UUID> queues = departmentIds(person);
        Map<UUID, Task> touched = new LinkedHashMap<>();

        if (ACTIVE.equals(person.getActive()) && !queues.isEmpty()) {
            for (Task task : taskRepository.findByAssigneeTypeAndAssigneeDepartmentIdIn(TYPE_QUEUE, queues)) {
                if (isOpen(task)
                        && assignmentRepository.findByTaskIdAndPersonId(task.getId(), person.getId()).isEmpty()) {
                    assignmentRepository.save(
                            new TaskAssignment(task.getId(), person.getId(), task.getAssigneeDepartmentId()));
                }
            }
        }

        for (TaskAssignment row : assignmentRepository.findByPersonId(person.getId())) {
            if (row.getDepartmentId() == null || queues.contains(row.getDepartmentId()) || row.isCompleted()) {
                continue;
            }
            Task task = taskRepository.findById(row.getTaskId()).orElse(null);
            if (task != null && isOpen(task)) {
                assignmentRepository.delete(row);
                touched.put(task.getId(), task);
            }
        }

        // Whoever is left may all have passed already
        touched.values().forEach(this::refreshTaskStatus);
    }

    /** Before [personId] is deleted: unassigns them and drops their rows. */
    @Transactional
    public void removePerson(UUID personId) {
        Map<UUID, Task> touched = new LinkedHashMap<>();

        for (Task task : taskRepository.findByAssigneePersonId(personId)) {
            clearAssignee(task);
            touched.put(task.getId(), taskRepository.save(task));
        }

        List<TaskAssignment> rows = assignmentRepository.findByPersonId(personId);
        for (TaskAssignment row : rows) {
            touched.computeIfAbsent(row.getTaskId(), id -> taskRepository.findById(id).orElse(null));
        }
        assignmentRepository.deleteAll(rows);

        touched.values().stream().filter(Objects::nonNull).forEach(this::refreshTaskStatus);
    }

    /**
     * Moves [task] along by its quiz: to {@code concluido} once everyone it reaches has
     * passed, and to {@code em treinamento} on the first attempt while it is still
     * waiting. Only tasks with a quiz move; a cancelled or finished one never does,
     * and nothing here moves a task back.
     */
    @Transactional
    public void refreshTaskStatus(Task task) {
        String status = task.getStatus();
        if (TASK_CANCELLED.equals(status) || TASK_DONE.equals(status)) {
            return;
        }
        if (!questionRepository.existsByTaskId(task.getId())) {
            return;
        }
        List<TaskAssignment> rows = assignmentRepository.findByTaskId(task.getId());
        if (rows.isEmpty()) {
            return;
        }

        String next = null;
        if (rows.stream().allMatch(TaskAssignment::isCompleted)) {
            next = TASK_DONE;
        } else if ((TASK_PENDING.equals(status) || TASK_SCHEDULED.equals(status))
                && rows.stream().anyMatch(row -> row.getAttempts() > 0)) {
            next = TASK_IN_TRAINING;
        }

        if (next != null) {
            task.setStatus(next);
            taskRepository.save(task);
        }
    }

    /** {@code GET /task/{id}/assignments}: each person's progress. ADMIN and SUPERVISOR. */
    @Transactional(readOnly = true)
    public List<AssigneeProgressResponse> progress(UUID taskId) {
        currentUser.requirePrivileged();
        if (!taskRepository.existsById(taskId)) {
            throw new TaskNotFoundException(taskId);
        }

        List<TaskAssignment> rows = assignmentRepository.findByTaskId(taskId);
        Map<UUID, String> people = namesById(userRepository.findAllById(
                rows.stream().map(TaskAssignment::getPersonId).collect(Collectors.toSet())),
                User::getId, User::getName);
        Map<UUID, String> queues = namesById(departmentRepository.findAllById(
                rows.stream().map(TaskAssignment::getDepartmentId).filter(Objects::nonNull)
                        .collect(Collectors.toSet())),
                Department::getId, Department::getName);

        return rows.stream()
                .map(row -> new AssigneeProgressResponse(
                        row.getId(),
                        row.getPersonId(),
                        people.getOrDefault(row.getPersonId(), "Usuário removido"),
                        row.getDepartmentId() == null ? TYPE_USER : TYPE_QUEUE,
                        row.getDepartmentId() == null ? null : queues.get(row.getDepartmentId()),
                        row.getStatus(),
                        row.getAttempts(),
                        row.getBestScore(),
                        row.getLastAttemptAt(),
                        row.getCompletedAt()))
                .sorted(Comparator.comparing(AssigneeProgressResponse::personName, String.CASE_INSENSITIVE_ORDER))
                .toList();
    }

    /** {@code GET /user/me/assignments}: the caller's tasks, unfinished first. */
    @Transactional(readOnly = true)
    public List<MyAssignmentResponse> mine() {
        User me = currentUser.person();
        List<TaskAssignment> rows = assignmentRepository.findByPersonId(me.getId());
        if (rows.isEmpty()) {
            return List.of();
        }

        Set<UUID> taskIds = rows.stream().map(TaskAssignment::getTaskId).collect(Collectors.toSet());
        Map<UUID, Task> tasks = taskRepository.findAllById(taskIds).stream()
                .collect(Collectors.toMap(Task::getId, Function.identity()));
        Map<UUID, Integer> questionCounts = questionCounts(taskIds);

        List<MyAssignmentResponse> mine = new ArrayList<>();
        for (TaskAssignment row : rows) {
            Task task = tasks.get(row.getTaskId());
            if (task == null || TASK_CANCELLED.equals(task.getStatus())) {
                continue;
            }
            Business business = task.getBusiness();
            mine.add(new MyAssignmentResponse(
                    row.getId(),
                    task.getId(),
                    task.getName(),
                    business != null ? business.getId() : null,
                    business != null ? business.getName() : null,
                    task.getStatus(),
                    row.getStatus(),
                    row.getAttempts(),
                    row.getBestScore(),
                    questionCounts.getOrDefault(task.getId(), 0),
                    row.getCreatedAt(),
                    row.getCompletedAt()));
        }

        mine.sort(Comparator
                .comparing((MyAssignmentResponse a) -> TaskAssignment.COMPLETED.equals(a.status()))
                .thenComparing(MyAssignmentResponse::assignedAt, Comparator.nullsLast(Comparator.reverseOrder())));
        return mine;
    }

    /** How many questions each task's quiz has; tasks without one are left out. */
    public Map<UUID, Integer> questionCounts(Collection<UUID> taskIds) {
        if (taskIds.isEmpty()) {
            return Map.of();
        }
        Map<UUID, Integer> counts = new HashMap<>();
        for (Object[] row : questionRepository.countByTaskIds(taskIds)) {
            counts.put((UUID) row[0], ((Number) row[1]).intValue());
        }
        return counts;
    }

    /** Each task's progress summary; tasks nobody is assigned to are left out. */
    public Map<UUID, TaskResponse.Progress> progressOf(Collection<UUID> taskIds) {
        if (taskIds.isEmpty()) {
            return Map.of();
        }
        Map<UUID, int[]> counts = new HashMap<>();
        for (Object[] row : assignmentRepository.countByTaskIdsAndStatus(taskIds)) {
            int[] count = counts.computeIfAbsent((UUID) row[0], id -> new int[3]);
            int n = ((Number) row[2]).intValue();
            count[0] += n;
            if (TaskAssignment.COMPLETED.equals(row[1])) {
                count[1] += n;
            } else if (TaskAssignment.IN_PROGRESS.equals(row[1])) {
                count[2] += n;
            }
        }
        Map<UUID, TaskResponse.Progress> progress = new HashMap<>();
        counts.forEach((id, c) -> progress.put(id, new TaskResponse.Progress(c[0], c[1], c[2])));
        return progress;
    }

    /** Each assigned task's assignee, with the person's or the queue's name. */
    public Map<UUID, TaskResponse.Assignee> assigneesOf(Collection<Task> tasks) {
        Set<UUID> personIds = new HashSet<>();
        Set<UUID> queueIds = new HashSet<>();
        for (Task task : tasks) {
            if (TYPE_USER.equals(task.getAssigneeType()) && task.getAssigneePersonId() != null) {
                personIds.add(task.getAssigneePersonId());
            } else if (TYPE_QUEUE.equals(task.getAssigneeType()) && task.getAssigneeDepartmentId() != null) {
                queueIds.add(task.getAssigneeDepartmentId());
            }
        }
        if (personIds.isEmpty() && queueIds.isEmpty()) {
            return Map.of();
        }

        Map<UUID, String> people = personIds.isEmpty() ? Map.of()
                : namesById(userRepository.findAllById(personIds), User::getId, User::getName);
        Map<UUID, String> queues = queueIds.isEmpty() ? Map.of()
                : namesById(departmentRepository.findAllById(queueIds), Department::getId, Department::getName);

        Map<UUID, TaskResponse.Assignee> assignees = new HashMap<>();
        for (Task task : tasks) {
            if (TYPE_USER.equals(task.getAssigneeType()) && task.getAssigneePersonId() != null) {
                UUID id = task.getAssigneePersonId();
                assignees.put(task.getId(), new TaskResponse.Assignee(TYPE_USER, id, people.get(id)));
            } else if (TYPE_QUEUE.equals(task.getAssigneeType()) && task.getAssigneeDepartmentId() != null) {
                UUID id = task.getAssigneeDepartmentId();
                assignees.put(task.getId(), new TaskResponse.Assignee(TYPE_QUEUE, id, queues.get(id)));
            }
        }
        return assignees;
    }

    /** Everyone [task] reaches, mapped to the queue they are reached through (null if directly). */
    private Map<UUID, UUID> targetsOf(Task task) {
        Map<UUID, UUID> targets = new LinkedHashMap<>();
        if (TYPE_USER.equals(task.getAssigneeType()) && task.getAssigneePersonId() != null) {
            targets.put(task.getAssigneePersonId(), null);
        } else if (TYPE_QUEUE.equals(task.getAssigneeType()) && task.getAssigneeDepartmentId() != null) {
            for (User member : userRepository.findByDepartmentId(task.getAssigneeDepartmentId())) {
                if (ACTIVE.equals(member.getActive())) {
                    targets.put(member.getId(), task.getAssigneeDepartmentId());
                }
            }
        }
        return targets;
    }

    private static void clearAssignee(Task task) {
        task.setAssigneeType(null);
        task.setAssigneePersonId(null);
        task.setAssigneeDepartmentId(null);
        task.setAssigneeName(null);
    }

    private static boolean isOpen(Task task) {
        return !TASK_DONE.equals(task.getStatus()) && !TASK_CANCELLED.equals(task.getStatus());
    }

    private static Set<UUID> departmentIds(User person) {
        if (person.getDepartments() == null) {
            return Set.of();
        }
        return person.getDepartments().stream().map(Department::getId).collect(Collectors.toSet());
    }

    private static <T> Map<UUID, String> namesById(List<T> items, Function<T, UUID> id, Function<T, String> name) {
        Map<UUID, String> names = new HashMap<>();
        for (T item : items) {
            names.put(id.apply(item), name.apply(item));
        }
        return names;
    }
}
