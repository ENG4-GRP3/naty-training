package com.naty.training.dto;

import java.util.UUID;

import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.services.CurrentUserService;

/**
 * The signed-in user's profile ({@code GET /user/me}). The field names are the
 * ones the web profile page already reads; CPF, description and creation date
 * are not stored, so they are absent.
 *
 * @param username the login name, which never changes with {@code name}
 * @param role     the most privileged role held (ADMIN, SUPERVISOR or the common one)
 */
public record MeResponse(
        UUID id,
        String username,
        String name,
        String email,
        String phone,
        String active,
        String role) {

    public static MeResponse from(Users account, User person) {
        return new MeResponse(
                person.getId(),
                account.getUsername(),
                person.getName(),
                person.getEmail(),
                person.getPhone(),
                person.getActive(),
                CurrentUserService.highestRole(account.getRoles()));
    }
}
