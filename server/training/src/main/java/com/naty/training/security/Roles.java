package com.naty.training.security;

import java.util.Collection;
import java.util.Locale;

import com.naty.training.exception.BusinessException;

/**
 * The three authorities, as stored in {@code permission.description}.
 *
 * <p>V4 seeded the common user as {@code COMMMON_USER} (three Ms). Everything that
 * reads a role also accepts the correct spelling, so fixing the seed later does not
 * break anyone.
 */
public final class Roles {

    public static final String ADMIN = "ADMIN";
    public static final String SUPERVISOR = "SUPERVISOR";

    /** The common user, spelled as V4 stored it. */
    public static final String COMMON_USER = "COMMMON_USER";

    /** The correct spelling, accepted wherever a role is read. */
    public static final String COMMON_USER_FIXED = "COMMON_USER";

    private Roles() {
    }

    public static boolean isAdmin(Collection<String> roles) {
        return roles != null && roles.contains(ADMIN);
    }

    /** ADMIN or SUPERVISOR: the roles that see other people's data. */
    public static boolean isPrivileged(Collection<String> roles) {
        return roles != null && (roles.contains(ADMIN) || roles.contains(SUPERVISOR));
    }

    public static boolean isCommonUser(String role) {
        return COMMON_USER.equals(role) || COMMON_USER_FIXED.equals(role);
    }

    /**
     * Maps a role a client asked for onto the stored authority. No role means a
     * common user; anything unknown is a 400.
     */
    public static String normalize(String requested) {
        if (requested == null || requested.isBlank()) {
            return COMMON_USER;
        }
        return switch (requested.trim().toUpperCase(Locale.ROOT)) {
            case "ADMIN", "ADMINISTRADOR" -> ADMIN;
            case "SUPERVISOR" -> SUPERVISOR;
            case "USER", "USUARIO", "USUÁRIO", COMMON_USER, COMMON_USER_FIXED -> COMMON_USER;
            default -> throw new BusinessException("Perfil inválido: " + requested);
        };
    }
}
