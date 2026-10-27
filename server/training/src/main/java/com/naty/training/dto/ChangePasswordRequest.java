package com.naty.training.dto;

/** Body of {@code PUT /user/me/password}. */
public record ChangePasswordRequest(
        String currentPassword,
        String newPassword) {
}
