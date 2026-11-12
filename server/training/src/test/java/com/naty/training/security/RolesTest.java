package com.naty.training.security;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.naty.training.exception.BusinessException;

public class RolesTest {

    @Test
    @DisplayName("No role means a common user, stored with V4's spelling")
    public void testNormalizeDefault() {
        assertEquals("COMMMON_USER", Roles.normalize(null));
        assertEquals("COMMMON_USER", Roles.normalize("  "));
    }

    @Test
    @DisplayName("Every way of naming a role lands on the stored authority")
    public void testNormalize() {
        assertEquals("ADMIN", Roles.normalize("admin"));
        assertEquals("ADMIN", Roles.normalize("Administrador"));
        assertEquals("SUPERVISOR", Roles.normalize(" supervisor "));
        for (String user : List.of("USER", "usuario", "Usuário", "COMMON_USER", "COMMMON_USER")) {
            assertEquals("COMMMON_USER", Roles.normalize(user), user);
        }
        assertThrows(BusinessException.class, () -> Roles.normalize("DONO"));
    }

    @Test
    @DisplayName("Both spellings of the common user are read as one")
    public void testCommonUserSpellings() {
        assertTrue(Roles.isCommonUser("COMMMON_USER"));
        assertTrue(Roles.isCommonUser("COMMON_USER"));
        assertFalse(Roles.isCommonUser("ADMIN"));
    }

    @Test
    public void testPrivileged() {
        assertTrue(Roles.isPrivileged(List.of("SUPERVISOR")));
        assertTrue(Roles.isPrivileged(List.of("COMMMON_USER", "ADMIN")));
        assertFalse(Roles.isPrivileged(List.of("COMMMON_USER")));
        assertFalse(Roles.isAdmin(List.of("SUPERVISOR")));
        assertFalse(Roles.isAdmin(null));
    }
}
