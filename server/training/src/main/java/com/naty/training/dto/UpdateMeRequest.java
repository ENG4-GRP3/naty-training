package com.naty.training.dto;

/**
 * Body of {@code PUT /user/me}. A {@code null} field is left as it is; an
 * empty email or phone clears it. Role, situation and login name are not
 * the user's to change.
 */
public record UpdateMeRequest(
        String name,
        String email,
        String phone) {
}
