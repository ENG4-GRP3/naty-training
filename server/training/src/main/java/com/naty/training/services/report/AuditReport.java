package com.naty.training.services.report;

import java.time.LocalDate;
import java.time.ZonedDateTime;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;

/**
 * What the audit report says, before it is drawn.
 *
 * @param generatedBy  the name of whoever asked for it
 * @param businessName the company it is limited to; null for all of them
 * @param from         first day covered; null when open
 * @param to           last day covered; null when open
 * @param events       oldest first
 */
public record AuditReport(
        ZonedDateTime generatedAt,
        String generatedBy,
        String businessName,
        LocalDate from,
        LocalDate to,
        List<AuditEventResponse> events) {

    /** The actor of changes nobody was signed in for, as {@code AuditRevisionListener} stores it. */
    static final String SYSTEM_ACTOR = "system";

    public AuditReport {
        events = List.copyOf(events);
    }

    /** How many different tasks the events are about. */
    long taskCount() {
        return events.stream().map(AuditEventResponse::taskId).filter(Objects::nonNull).distinct().count();
    }

    /** How many different people acted; the system is not one. */
    long peopleCount() {
        return events.stream().map(AuditEventResponse::actor)
                .filter(actor -> !SYSTEM_ACTOR.equals(actor))
                .distinct().count();
    }

    /** How many events of each kind there are, in the order the kinds are declared. */
    Map<AuditAction, Integer> countByAction() {
        Map<AuditAction, Integer> counts = new EnumMap<>(AuditAction.class);
        events.forEach(event -> counts.merge(event.action(), 1, Integer::sum));
        return counts;
    }
}
