package com.naty.training.services;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.logging.Logger;

import org.hibernate.envers.AuditReader;
import org.hibernate.envers.AuditReaderFactory;
import org.hibernate.envers.RevisionType;
import org.hibernate.envers.query.AuditEntity;
import org.hibernate.envers.query.AuditQuery;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;
import com.naty.training.models.Business;
import com.naty.training.models.Task;
import com.naty.training.models.audit.AuditRevisionEntity;

import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;

/**
 * Builds the deployment timeline (audit trail) by reading Hibernate Envers revisions
 * of {@link Task}. Every persisted change (create/move/schedule/cancel/restore/etapa
 * toggle/delete) produces a revision automatically, so no manual logging lives in the
 * business services. This class turns those raw revisions into human-readable events
 * by diffing each snapshot against the previous one for the same task.
 */
@Service
public class AuditService {

    private static final int DEFAULT_PAGE_SIZE = 50;
    private static final String SYSTEM_USER = "system";

    @PersistenceContext
    private EntityManager entityManager;

    private final Logger logger = Logger.getLogger(AuditService.class.getName());

    /**
     * Returns the global task timeline, newest first.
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
        logger.info("Montando a linha do tempo de auditoria das tarefas");

        boolean privileged = isPrivileged(auth);
        String username = auth != null ? auth.getName() : null;

        List<Object[]> rows = queryRevisions(businessId);

        // Group a task's revisions together (preserving ascending revision order) so we
        // can diff each snapshot against the previous one to label the change.
        Map<UUID, List<Object[]>> byTask = new LinkedHashMap<>();
        for (Object[] row : rows) {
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

                // RBAC: ADMIN/SUPERVISOR see all; a common user only sees tasks they are
                // responsible for. `responsible` is free text with no user<->task FK yet,
                // so this is a best-effort name match (see plan limitation).
                if (privileged || (username != null && username.equals(current.getResponsible()))) {
                    events.add(toEvent(current, previous, revInfo, type));
                }
                previous = current;
            }
        }

        applyDateFilter(events, from, to);
        events.sort(Comparator.comparingLong(AuditEventResponse::rev).reversed());
        return paginate(events, page, size);
    }

    @SuppressWarnings("unchecked")
    private List<Object[]> queryRevisions(UUID businessId) {
        AuditReader reader = AuditReaderFactory.get(entityManager);
        AuditQuery query = reader.createQuery()
                .forRevisionsOfEntity(Task.class, false, true)
                .addOrder(AuditEntity.revisionNumber().asc());
        if (businessId != null) {
            query.add(AuditEntity.relatedId("business").eq(businessId));
        }
        return query.getResultList();
    }

    private AuditEventResponse toEvent(Task current, Task previous, AuditRevisionEntity revInfo, RevisionType type) {
        LocalDateTime at = LocalDateTime.ofInstant(Instant.ofEpochMilli(revInfo.getTimestamp()),
                ZoneId.systemDefault());
        String actor = revInfo.getUsername() != null ? revInfo.getUsername() : SYSTEM_USER;

        UUID businessId = null;
        String businessName = null;
        try {
            Business business = current.getBusiness();
            if (business != null) {
                businessId = business.getId();
                businessName = business.getName();
            }
        } catch (RuntimeException ex) {
            // The (non-audited) business may have been removed since this revision; leave it null.
        }

        AuditAction action;
        String description;
        if (type == RevisionType.DEL) {
            action = AuditAction.DELETED;
            description = "excluiu a tarefa";
        } else if (type == RevisionType.ADD || previous == null) {
            action = AuditAction.CREATED;
            description = "criou a tarefa";
        } else {
            Change change = describeChange(previous, current);
            action = change.action();
            description = change.description();
        }

        return new AuditEventResponse(revInfo.getId(), at, actor, current.getId(), current.getName(),
                businessId, businessName, current.getDepartment(), current.getStatus(), action, description);
    }

    /** Compares two consecutive snapshots of the same task and labels the change. */
    private Change describeChange(Task prev, Task curr) {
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
        return new Change(AuditAction.UPDATED, "atualizou a tarefa");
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
        return auth.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .anyMatch(a -> "ADMIN".equals(a) || "SUPERVISOR".equals(a));
    }

    private String statusLabel(String status) {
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

    private record Change(AuditAction action, String description) {
    }

    private record Etapa(String name, boolean done) {
    }

    private record EtapaDiff(String name, boolean completed) {
    }
}
