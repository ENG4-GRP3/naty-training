package com.naty.training.dto;

import java.util.UUID;

/**
 * Who a task is assigned to: {@code type} is {@code USER} (with {@code personId}),
 * {@code QUEUE} (with {@code departmentId}), or null to leave it unassigned.
 */
public record AssigneeRequest(String type, UUID personId, UUID departmentId) {
}
