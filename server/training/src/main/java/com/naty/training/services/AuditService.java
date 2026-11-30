package com.naty.training.services;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Predicate;
import java.util.logging.Logger;

import org.hibernate.envers.AuditReader;
import org.hibernate.envers.AuditReaderFactory;
import org.hibernate.envers.RevisionType;
import org.hibernate.envers.query.AuditEntity;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;
import com.naty.training.models.Business;
import com.naty.training.models.Department;
import com.naty.training.models.QuizAttempt;
import com.naty.training.models.Task;
import com.naty.training.models.User;
import com.naty.training.models.audit.AuditRevisionEntity;
import com.naty.training.repository.DepartmentRepository;
import com.naty.training.repository.TaskAssignmentRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.security.Roles;

import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;

/**
 * Builds the deployment timeline (audit trail) by reading Hibernate Envers revisions
 * of {@link Task} and {@link QuizAttempt}. Every persisted change (create/move/
 * schedule/cancel/restore/etapa toggle/assign/delete, and every quiz attempt)
 * produces a revision automatically, so no manual logging lives in the business
 * services. This class turns those raw revisions into human-readable events by
 * diffing each task snapshot against the previous one for the same task.
 */
@Service
public class AuditService {

    private static final int DEFAULT_PAGE_SIZE = 50;
    private static final String SYSTEM_USER = "system";
    private static final String TASK_EVENT = "task:";
    private static final String QUIZ_EVENT = "quiz:";

    @PersistenceContext
    private EntityManager entityManager;

    @Autowired
    private CurrentUserService currentUser;

    @Autowired
    private TaskAssignmentRepository assignmentRepository;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private DepartmentRepository departmentRepository;

    /** The zone event times and the date filter are in, whatever the server runs in. */
    @Value("${app.time-zone:America/Sao_Paulo}")
    private ZoneId zone;

    private final Logger logger = Logger.getLogger(AuditService.class.getName());

    /**
     * Returns one page of the global task timeline, newest first.
     *
     * @param businessId optional company filter (only events for that business)
     * @param from       optional inclusive lower bound (by event date)
     * @param to         optional inclusive upper bound (by event date)
     * @param page       1-based page index
     * @param size       page size (defaults to {@value #DEFAULT_PAGE_SIZE})
     * @param auth       the authenticated caller, used for RBAC scoping
     */
    @Transactional(readOnly = true)
    public List<AuditEventResponse> getTaskTimeline(UUID businessId, LocalDate from, LocalDate to,
            int page, int size, Authentication auth) {
        return paginate(getTimelineEvents(businessId, from, to, auth), page, size);
    }

    /** The whole timeline for these filters, newest first, scoped to what [auth] may see. */
    @Transactional(readOnly = true)
    public List<AuditEventResponse> getTimelineEvents(UUID businessId, LocalDate from, LocalDate to,
            Authentication auth) {
        logger.info("Montando a linha do tempo de auditoria das tarefas");

        boolean privileged = isPrivileged(auth);
        String username = auth != null ? auth.getName() : null;
        Caller caller = privileged ? null : resolveCaller();

        // RBAC: ADMIN/SUPERVISOR see all; a common user sees the tasks assigned to them,
        // those they are responsible for, and only their own attempts. `responsible` is
        // free text, so that part is a best-effort name match.
        List<AuditEventResponse> events = toEvents(queryRevisions(), queryAttemptRevisions(), businessId,
                task -> privileged || canSee(task, username, caller),
                attempt -> privileged
                        || (caller != null && Objects.equals(caller.personId(), attempt.getPersonId())));

        applyDateFilter(events, from, to);
        // Newest first. Within one revision, the task change an attempt caused sits above
        // the attempt itself, so the timeline reads "answered, then moved" bottom-up.
        events.sort(Comparator.comparingLong(AuditEventResponse::rev).reversed()
                .thenComparing(event -> event.id().startsWith(QUIZ_EVENT) ? 1 : 0));
        return events;
    }

    /**
     * Turns revision rows ({@code [entity, revision, type]}, oldest first) into events.
     *
     * <p>The company filter is applied to each event, by the company its task had at that
     * moment, and never to the rows: a task can change company, and diffing only part of
     * its revisions would label the move as a creation and keep attempts made after it left.
     */
    List<AuditEventResponse> toEvents(List<Object[]> taskRows, List<Object[]> attemptRows, UUID businessId,
            Predicate<Task> visibleTask, Predicate<QuizAttempt> visibleAttempt) {
        Names names = new Names();

        // Group a task's revisions together (preserving ascending revision order) so we
        // can diff each snapshot against the previous one to label the change.
        Map<UUID, List<Object[]>> byTask = new LinkedHashMap<>();
        for (Object[] row : taskRows) {
            Task snapshot = (Task) row[0];
            byTask.computeIfAbsent(snapshot.getId(), k -> new ArrayList<>()).add(row);
        }

        List<AuditEventResponse> events = new ArrayList<>();
        for (List<Object[]> revisions : byTask.values()) {
            Task previous = null;
            for (Object[] row : revisions) {
                Task current = (Task) row[0];
                AuditRevisionEntity revInfo = (AuditRevisionEntity) row[1];
                RevisionType type = (RevisionType) row[2];

                if (visibleTask.test(current)) {
                    events.add(toEvent(current, previous, revInfo, type, names));
                }
                previous = current;
            }
        }

        for (Object[] row : attemptRows) {
            QuizAttempt attempt = (QuizAttempt) row[0];
            AuditRevisionEntity revInfo = (AuditRevisionEntity) row[1];

            if (visibleAttempt.test(attempt)) {
                List<Object[]> taskRevisions = byTask.get(attempt.getTaskId());
                events.add(toQuizEvent(attempt, snapshotAt(taskRevisions, revInfo.getId()), revInfo));
            }
        }

        if (businessId != null) {
            events.removeIf(event -> !businessId.equals(event.businessId()));
        }
        return events;
    }

    @SuppressWarnings("unchecked")
    private List<Object[]> queryRevisions() {
        AuditReader reader = AuditReaderFactory.get(entityManager);
        return reader.createQuery()
                .forRevisionsOfEntity(Task.class, false, true)
                .addOrder(AuditEntity.revisionNumber().asc())
                .getResultList();
    }

    /** Attempts are only ever inserted, so their ADD revisions are the whole story. */
    @SuppressWarnings("unchecked")
    private List<Object[]> queryAttemptRevisions() {
        AuditReader reader = AuditReaderFactory.get(entityManager);
        return reader.createQuery()
                .forRevisionsOfEntity(QuizAttempt.class, false, true)
                .add(AuditEntity.revisionType().eq(RevisionType.ADD))
                .addOrder(AuditEntity.revisionNumber().asc())
                .getResultList();
    }

    private AuditEventResponse toEvent(Task current, Task previous, AuditRevisionEntity revInfo, RevisionType type,
            Names names) {
        AuditAction action;
        String description;
        if (type == RevisionType.DEL) {
            action = AuditAction.DELETED;
            description = "excluiu a tarefa";
        } else if (type == RevisionType.ADD || previous == null) {
            action = AuditAction.CREATED;
            String assignee = assigneeLabel(current, names);
            description = assignee == null ? "criou a tarefa" : "criou a tarefa e a atribuiu " + assignee;
        } else {
            Change change = describeChange(previous, current, names);
            action = change.action();
            description = change.description();
        }

        BusinessRef business = businessOf(current);
        return new AuditEventResponse(TASK_EVENT + revInfo.getId() + ":" + current.getId(), revInfo.getId(),
                timeOf(revInfo), actorOf(revInfo), current.getId(), current.getName(),
                business.id(), business.name(), current.getDepartment(), current.getStatus(), action, description,
                null);
    }

    /** [task] is the task as it was at the attempt's revision, or null if it never had one. */
    private AuditEventResponse toQuizEvent(QuizAttempt attempt, Task task, AuditRevisionEntity revInfo) {
        BusinessRef business = businessOf(task);
        return new AuditEventResponse(QUIZ_EVENT + attempt.getId(), revInfo.getId(),
                timeOf(revInfo), actorOf(revInfo), attempt.getTaskId(),
                task != null ? task.getName() : null,
                business.id(), business.name(),
                task != null ? task.getDepartment() : null,
                task != null ? task.getStatus() : null,
                attempt.isPassed() ? AuditAction.QUIZ_PASSED : AuditAction.QUIZ_FAILED,
                quizDescription(attempt.getCorrectCount(), attempt.getTotalCount(), attempt.getScore(),
                        attempt.isPassed()),
                attempt.getScore());
    }

    /** E.g. "respondeu o questionário e acertou 4 de 5 (80%): aprovado". */
    static String quizDescription(int correct, int total, int score, boolean passed) {
        return "respondeu o questionário e acertou " + correct + " de " + total + " (" + score + "%): "
                + (passed ? "aprovado" : "reprovado");
    }

    /** Compares two consecutive snapshots of the same task and labels the change. */
    private Change describeChange(Task prev, Task curr, Names names) {
        String oldStatus = nullToEmpty(prev.getStatus());
        String newStatus = nullToEmpty(curr.getStatus());

        if (!oldStatus.equals(newStatus)) {
            if ("cancelado".equals(newStatus)) {
                return new Change(AuditAction.CANCELLED, "cancelou a tarefa");
            }
            if ("cancelado".equals(oldStatus)) {
                return new Change(AuditAction.RESTORED, "reabriu a tarefa para " + statusLabel(newStatus));
            }
            if ("agendado".equals(newStatus)) {
                String when = curr.getCompleteAt() != null ? " para " + curr.getCompleteAt().toLocalDate() : "";
                return new Change(AuditAction.SCHEDULED, "agendou a tarefa" + when);
            }
            return new Change(AuditAction.MOVED, "moveu para " + statusLabel(newStatus));
        }

        if (!Objects.equals(prev.getAssigneeType(), curr.getAssigneeType())
                || !Objects.equals(prev.getAssigneePersonId(), curr.getAssigneePersonId())
                || !Objects.equals(prev.getAssigneeDepartmentId(), curr.getAssigneeDepartmentId())) {
            String assignee = assigneeLabel(curr, names);
            return assignee == null
                    ? new Change(AuditAction.ASSIGNED, "removeu a atribuição da tarefa")
                    : new Change(AuditAction.ASSIGNED, "atribuiu a tarefa " + assignee);
        }

        if (!nullToEmpty(prev.getStep()).equals(nullToEmpty(curr.getStep()))) {
            EtapaDiff diff = diffEtapas(prev.getStep(), curr.getStep());
            if (diff != null) {
                return diff.completed()
                        ? new Change(AuditAction.STEP_COMPLETED, "concluiu a etapa \"" + diff.name() + "\"")
                        : new Change(AuditAction.STEP_REOPENED, "reabriu a etapa \"" + diff.name() + "\"");
            }
            return new Change(AuditAction.UPDATED, "atualizou as etapas");
        }

        if (!nullToEmpty(prev.getName()).equals(nullToEmpty(curr.getName()))) {
            return new Change(AuditAction.UPDATED, "renomeou a tarefa para \"" + curr.getName() + "\"");
        }
        if (!nullToEmpty(prev.getResponsible()).equals(nullToEmpty(curr.getResponsible()))) {
            String who = isBlank(curr.getResponsible()) ? "ninguém" : curr.getResponsible();
            return new Change(AuditAction.UPDATED, "alterou o responsável para " + who);
        }
        if (!nullToEmpty(prev.getDepartment()).equals(nullToEmpty(curr.getDepartment()))) {
            return new Change(AuditAction.UPDATED, "atualizou as filas");
        }
        String video = videoChange(prev.getQuizVideoUrl(), curr.getQuizVideoUrl());
        if (video != null) {
            return new Change(AuditAction.UPDATED, video);
        }
        return new Change(AuditAction.UPDATED, "atualizou a tarefa");
    }

    /** How the quiz video changed between two revisions, or null when it didn't. */
    static String videoChange(String prev, String curr) {
        if (Objects.equals(prev, curr)) {
            return null;
        }
        if (prev == null) {
            return "adicionou um vídeo ao questionário";
        }
        return curr == null ? "removeu o vídeo do questionário" : "trocou o vídeo do questionário";
    }

    /**
     * "a Maria" or "à fila Suporte", to follow "atribuiu a tarefa"; null when unassigned.
     * Uses the name as it was when assigned, so it survives the person being deleted.
     */
    private String assigneeLabel(Task task, Names names) {
        if ("USER".equals(task.getAssigneeType()) && task.getAssigneePersonId() != null) {
            String name = task.getAssigneeName() != null ? task.getAssigneeName()
                    : names.person(task.getAssigneePersonId());
            return name != null ? "a " + name : "a um usuário removido";
        }
        if ("QUEUE".equals(task.getAssigneeType()) && task.getAssigneeDepartmentId() != null) {
            String name = task.getAssigneeName() != null ? task.getAssigneeName()
                    : names.queue(task.getAssigneeDepartmentId());
            return name != null ? "à fila " + name : "a uma fila removida";
        }
        return null;
    }

    /**
     * Decodes the {@code step} strings of two snapshots and returns the single etapa whose
     * done-flag flipped, or {@code null} for structural changes (etapa added/removed/renamed).
     * Mirrors the frontend {@code decodeEtapas} encoding ({@code "1::name|0::name"}).
     */
    private EtapaDiff diffEtapas(String oldStep, String newStep) {
        Map<String, Boolean> oldByName = new HashMap<>();
        for (Etapa e : decodeEtapas(oldStep)) {
            oldByName.put(e.name(), e.done());
        }
        for (Etapa e : decodeEtapas(newStep)) {
            Boolean was = oldByName.get(e.name());
            if (was != null && was.booleanValue() != e.done()) {
                return new EtapaDiff(e.name(), e.done());
            }
        }
        return null;
    }

    private List<Etapa> decodeEtapas(String raw) {
        List<Etapa> etapas = new ArrayList<>();
        if (raw == null || raw.isBlank()) {
            return etapas;
        }
        for (String piece : raw.split("\\|")) {
            if (piece.isEmpty()) {
                continue;
            }
            int idx = piece.indexOf("::");
            if (idx == -1) {
                etapas.add(new Etapa(piece, false));
            } else {
                boolean done = "1".equals(piece.substring(0, idx));
                etapas.add(new Etapa(piece.substring(idx + 2), done));
            }
        }
        return etapas;
    }

    /** The last of [revisions] at or before [rev]; the first one if all are later. */
    private static Task snapshotAt(List<Object[]> revisions, int rev) {
        if (revisions == null || revisions.isEmpty()) {
            return null;
        }
        Task found = (Task) revisions.get(0)[0];
        for (Object[] row : revisions) {
            if (((AuditRevisionEntity) row[1]).getId() > rev) {
                break;
            }
            found = (Task) row[0];
        }
        return found;
    }

    /** The common user making the request, or null if their profile can't be found. */
    private Caller resolveCaller() {
        try {
            User me = currentUser.person();
            return new Caller(me.getId(), new HashSet<>(assignmentRepository.findTaskIdsByPersonId(me.getId())));
        } catch (RuntimeException ex) {
            // Every account has a person since V20; without one, only the name match is left
            return null;
        }
    }

    private static boolean canSee(Task task, String username, Caller caller) {
        if (username != null && username.equals(task.getResponsible())) {
            return true;
        }
        return caller != null && caller.taskIds().contains(task.getId());
    }

    private LocalDateTime timeOf(AuditRevisionEntity revInfo) {
        return LocalDateTime.ofInstant(Instant.ofEpochMilli(revInfo.getTimestamp()), zone);
    }

    private static String actorOf(AuditRevisionEntity revInfo) {
        return revInfo.getUsername() != null ? revInfo.getUsername() : SYSTEM_USER;
    }

    private static BusinessRef businessOf(Task task) {
        if (task == null) {
            return BusinessRef.NONE;
        }
        try {
            Business business = task.getBusiness();
            if (business != null) {
                return new BusinessRef(business.getId(), business.getName());
            }
        } catch (RuntimeException ex) {
            // The (non-audited) business may have been removed since this revision; leave it null.
        }
        return BusinessRef.NONE;
    }

    private void applyDateFilter(List<AuditEventResponse> events, LocalDate from, LocalDate to) {
        if (from == null && to == null) {
            return;
        }
        LocalDateTime fromDt = from != null ? from.atStartOfDay() : null;
        LocalDateTime toDt = to != null ? to.plusDays(1).atStartOfDay() : null; // end day inclusive
        events.removeIf(e -> (fromDt != null && e.at().isBefore(fromDt))
                || (toDt != null && !e.at().isBefore(toDt)));
    }

    private List<AuditEventResponse> paginate(List<AuditEventResponse> events, int page, int size) {
        int pageSize = size > 0 ? size : DEFAULT_PAGE_SIZE;
        int pageIndex = Math.max(page, 1) - 1;
        int fromIdx = Math.min(pageIndex * pageSize, events.size());
        int toIdx = Math.min(fromIdx + pageSize, events.size());
        return new ArrayList<>(events.subList(fromIdx, toIdx));
    }

    private boolean isPrivileged(Authentication auth) {
        if (auth == null) {
            return false;
        }
        return Roles.isPrivileged(auth.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .toList());
    }

    /** The status as people read it: "em treinamento" is "Em Treinamento". */
    public static String statusLabel(String status) {
        if (status == null) {
            return "";
        }
        return switch (status) {
            case "pendente" -> "Pendente";
            case "agendado" -> "Agendado";
            case "em treinamento" -> "Em Treinamento";
            case "concluido" -> "Concluído";
            case "cancelado" -> "Cancelado";
            default -> status;
        };
    }

    private String nullToEmpty(String value) {
        return value == null ? "" : value;
    }

    private boolean isBlank(String value) {
        return value == null || value.isBlank();
    }

    /** Person and queue names, looked up once per timeline. Null when one is gone. */
    private final class Names {

        private final Map<UUID, String> people = new HashMap<>();
        private final Map<UUID, String> queues = new HashMap<>();

        String person(UUID id) {
            return people.computeIfAbsent(id, key -> userRepository.findById(key).map(User::getName).orElse(null));
        }

        String queue(UUID id) {
            return queues.computeIfAbsent(id,
                    key -> departmentRepository.findById(key).map(Department::getName).orElse(null));
        }
    }

    private record Caller(UUID personId, Set<UUID> taskIds) {
    }

    private record BusinessRef(UUID id, String name) {

        static final BusinessRef NONE = new BusinessRef(null, null);
    }

    private record Change(AuditAction action, String description) {
    }

    private record Etapa(String name, boolean done) {
    }

    private record EtapaDiff(String name, boolean completed) {
    }
}
