package com.naty.training.services.report;

import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.List;
import java.util.UUID;
import java.util.logging.Logger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Service;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.models.Business;
import com.naty.training.models.Users;
import com.naty.training.repository.BusinessRepository;
import com.naty.training.services.AuditService;
import com.naty.training.services.CurrentUserService;

/** Exports the deployment timeline as a PDF, for internal management. */
@Service
public class AuditReportService {

    /** The report is built in memory, so it is limited; a shorter period gets under it. */
    static final int MAX_EVENTS = 5000;

    @Autowired
    private AuditService auditService;

    @Autowired
    private BusinessRepository businessRepository;

    @Autowired
    private CurrentUserService currentUser;

    @Value("${app.time-zone:America/Sao_Paulo}")
    private ZoneId zone;

    private final Logger logger = Logger.getLogger(AuditReportService.class.getName());

    /**
     * The PDF of the timeline for these filters. ADMIN and SUPERVISOR only: it has
     * everyone's actions and quiz results.
     */
    public byte[] generate(UUID businessId, LocalDate from, LocalDate to, Authentication auth) {
        return AuditReportPdf.render(build(businessId, from, to, auth));
    }

    AuditReport build(UUID businessId, LocalDate from, LocalDate to, Authentication auth) {
        Users account = currentUser.requirePrivileged();
        if (from != null && to != null && from.isAfter(to)) {
            throw new BusinessException("A data inicial não pode ser depois da data final.");
        }
        String businessName = businessId == null ? null
                : businessRepository.findById(businessId).map(Business::getName)
                        .orElseThrow(() -> new BusinessNotFoundException(businessId));

        logger.info("Gerando o relatório de auditoria");
        List<AuditEventResponse> events = auditService.getTimelineEvents(businessId, from, to, auth);
        if (events.size() > MAX_EVENTS) {
            throw new BusinessException("São " + events.size() + " eventos, e um relatório comporta até "
                    + MAX_EVENTS + ". Escolha um período menor ou uma empresa.");
        }

        // The timeline is newest first; on paper it reads as a story
        return new AuditReport(ZonedDateTime.now(zone), currentUser.person(account).getName(), businessName,
                from, to, events.reversed());
    }
}
