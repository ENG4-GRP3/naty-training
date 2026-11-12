package com.naty.training.dto;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Request payload for creating/updating a Task. Carries the business as an id
 * instead of a nested entity so the service can resolve the managed
 * {@code Business} itself, avoiding ambiguous deserialization of the relation.
 */
public record TaskRequest(
        String name,
        String responsible,
        UUID businessId,
        String step,
        String department,
        String status,
        LocalDateTime completeAt) {
}
