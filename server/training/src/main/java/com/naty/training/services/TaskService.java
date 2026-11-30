package com.naty.training.services;

import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.logging.Logger;

import com.naty.training.dto.TaskRequest;
import com.naty.training.dto.TaskResponse;
import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.exception.TaskNotFoundException;
import com.naty.training.exception.infra.GlobalExceptionHandler;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.models.Business;
import com.naty.training.models.Task;
import com.naty.training.repository.BusinessRepository;
import com.naty.training.repository.TaskRepository;

@Service
public class TaskService {

    @Autowired
    private TaskRepository repository;

    @Autowired
    private BusinessRepository businessRepository;

    @Autowired
    private AssignmentService assignmentService;

    @Autowired
    private QuizService quizService;

    @Autowired
    private CurrentUserService currentUser;

    @Autowired
    private TaskAccessService access;

    Logger logger = Logger.getLogger(TaskService.class.getName());

    GlobalExceptionHandler globalExceptionHandler = new GlobalExceptionHandler();

    /** Every task for ADMIN and SUPERVISOR; only their own for a USER. */
    public List<Task> findAll() {
        logger.info("Procurando todos as tarefas");
        return access.visible(repository.findAll());
    }

    public List<Task> findByBusiness(UUID id) {
        logger.info("Procurando todos as tarefas dessa empresa");
        return access.visible(repository.findByBusinessId(id));
    }

    public Task findById(UUID id) {
        logger.info("Procurando a tarefa");
        Task task = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));
        access.requireAccess(task);
        return task;
    }

    /**
     * Creates a task (ADMIN and SUPERVISOR), with its assignee and quiz when the request
     * has them. Those two are for admins only, and land in the same transaction as the
     * task, so a bad quiz never leaves a half-created task behind.
     */
    @Transactional
    public Task createTask(TaskRequest request) {
        logger.info("Criando a tarefa");
        currentUser.requirePrivileged();
        boolean assigning = request.assignee() != null && request.assignee().type() != null
                && !request.assignee().type().isBlank();
        boolean withQuiz = request.quiz() != null && request.quiz().questions() != null
                && !request.quiz().questions().isEmpty();
        // A video alone is still validated, so it is refused rather than dropped
        boolean quizSent = withQuiz || QuizService.hasVideo(request.quiz());
        if (assigning || quizSent) {
            currentUser.requireAdmin();
        }

        Task task = new Task();
        applyRequest(task, request);
        if (assigning) {
            assignmentService.applyAssignee(task, request.assignee());
        }
        if (quizSent) {
            quizService.validate(request.quiz());
        }
        if (withQuiz) {
            // Before the first save, so the creation revision already has it
            task.setQuizVideoUrl(quizService.videoUrlFor(request.quiz()));
        }

        Task saved = repository.save(task);
        if (withQuiz) {
            quizService.writeQuiz(saved.getId(), request.quiz());
        }
        if (assigning) {
            assignmentService.syncTask(saved);
        }
        return saved;
    }

    /**
     * Replaces the task's own fields. Its assignee and quiz are left as they are: they
     * change through {@code PUT /task/{id}/assignment} and {@code PUT /task/{id}/quiz}.
     * A USER may only change their own tasks.
     */
    public Task updateTask(UUID id, TaskRequest request) {
        var entity = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));
        access.requireAccess(entity);

        applyRequest(entity, request);
        if (request.completeAt() != null) {
            entity.setCompleteAt(request.completeAt());
        }

        return repository.save(entity);
    }

    private void applyRequest(Task task, TaskRequest request) {
        task.setName(request.name());
        task.setResponsible(request.responsible());
        task.setStep(request.step());
        task.setDepartment(request.department());
        task.setStatus(request.status());
        task.setBusiness(resolveBusiness(request.businessId()));
        task.setCompleteAt(request.completeAt());
    }

    private Business resolveBusiness(UUID businessId) {
        if (businessId == null) {
            return null;
        }
        return businessRepository.findById(businessId)
                .orElseThrow(() -> new BusinessNotFoundException(businessId));
    }

    /** ADMIN and SUPERVISOR only. */
    public void deleteTask(UUID id) {
        currentUser.requirePrivileged();
        var entity = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));

        // Its quiz, assignments and attempts go with it (ON DELETE CASCADE)
        repository.delete(entity);
    }

    /** [tasks] as sent to clients: with assignee, quiz size and progress, in a few queries. */
    @Transactional(readOnly = true)
    public List<TaskResponse> toResponses(List<Task> tasks) {
        if (tasks.isEmpty()) {
            return List.of();
        }
        List<UUID> ids = tasks.stream().map(Task::getId).toList();
        Map<UUID, Integer> questionCounts = assignmentService.questionCounts(ids);
        Map<UUID, TaskResponse.Progress> progress = assignmentService.progressOf(ids);
        Map<UUID, TaskResponse.Assignee> assignees = assignmentService.assigneesOf(tasks);

        return tasks.stream()
                .map(task -> TaskResponse.from(task,
                        assignees.get(task.getId()),
                        questionCounts.getOrDefault(task.getId(), 0),
                        progress.getOrDefault(task.getId(), TaskResponse.Progress.NONE)))
                .toList();
    }

    public TaskResponse toResponse(Task task) {
        return toResponses(List.of(task)).get(0);
    }
}
