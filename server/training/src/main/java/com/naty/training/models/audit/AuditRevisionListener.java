package com.naty.training.models.audit;

import org.hibernate.envers.RevisionListener;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

/**
 * Stamps each Envers revision with the acting user. The username is read from the
 * Spring Security context populated by {@code JwtTokenFilter}; for unauthenticated
 * work (Flyway seeds, scheduled jobs, startup) it falls back to {@code "system"}.
 */
public class AuditRevisionListener implements RevisionListener {

    private static final String SYSTEM_USER = "system";
    private static final String ANONYMOUS_PRINCIPAL = "anonymousUser";

    @Override
    public void newRevision(Object revisionEntity) {
        AuditRevisionEntity revision = (AuditRevisionEntity) revisionEntity;
        revision.setUsername(resolveUsername());
    }

    private String resolveUsername() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()) {
            return SYSTEM_USER;
        }
        if (ANONYMOUS_PRINCIPAL.equals(auth.getPrincipal())) {
            return SYSTEM_USER;
        }
        String name = auth.getName();
        return (name == null || name.isBlank()) ? SYSTEM_USER : name;
    }
}
