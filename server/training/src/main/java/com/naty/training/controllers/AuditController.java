package com.naty.training.controllers;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.services.AuditService;

/**
 * Read-only endpoint for the deployment timeline (audit trail). Secured by the JWT
 * filter chain; RBAC scoping is applied inside {@link AuditService} from the caller's
 * authorities.
 */
@RestController
@RequestMapping("/history")
public class AuditController {

    @Autowired
    private AuditService service;

    /**
     * Global task timeline, newest first.
     *
     * @param businessId optional company filter
     * @param from       optional inclusive start date (yyyy-MM-dd)
     * @param to         optional inclusive end date (yyyy-MM-dd)
     * @param page       1-based page index
     * @param size       page size
     */
    @GetMapping
    public List<AuditEventResponse> timeline(
            @RequestParam(required = false) UUID businessId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "50") int size,
            Authentication authentication) {
        return service.getTaskTimeline(businessId, from, to, page, size, authentication);
    }
}
