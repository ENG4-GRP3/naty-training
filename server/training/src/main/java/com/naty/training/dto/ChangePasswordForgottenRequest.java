package com.naty.training.dto;

/** Body of {@code PUT /user/me/password}. */
public record ChangePasswordForgottenRequest(
        String password,
        String confirmPassword) {
}
