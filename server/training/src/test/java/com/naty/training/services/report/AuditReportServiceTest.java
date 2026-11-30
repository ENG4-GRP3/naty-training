package com.naty.training.services.report;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.test.util.ReflectionTestUtils;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;
import com.naty.training.exception.BusinessException;
import com.naty.training.exception.BusinessNotFoundException;
import com.naty.training.exception.ForbiddenException;
import com.naty.training.models.Business;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.repository.BusinessRepository;
import com.naty.training.services.AuditService;
import com.naty.training.services.CurrentUserService;

public class AuditReportServiceTest {

    @Mock
    private AuditService auditService;

    @Mock
    private BusinessRepository businessRepository;

    @Mock
    private CurrentUserService currentUser;

    @InjectMocks
    private AuditReportService service;

    private final UUID businessId = UUID.randomUUID();

    @BeforeEach
    public void setup() {
        MockitoAnnotations.openMocks(this);
        ReflectionTestUtils.setField(service, "zone", ZoneId.of("America/Sao_Paulo"));
        Users account = new Users();
        User person = new User();
        person.setName("Natália");
        when(currentUser.requirePrivileged()).thenReturn(account);
        when(currentUser.person(account)).thenReturn(person);
    }

    private static AuditEventResponse event(long rev, String actor, UUID taskId, AuditAction action) {
        return new AuditEventResponse("task:" + rev + ":" + taskId, rev, LocalDateTime.of(2026, 11, 10, 9, 0),
                actor, taskId, "Kanban", null, null, null, "pendente", action, "fez algo", null);
    }

    private void timelineIs(List<AuditEventResponse> events) {
        when(auditService.getTimelineEvents(any(), any(), any(), any())).thenReturn(events);
    }

    @Test
    @DisplayName("A common user is refused before anything is read")
    public void testCommonUserIsForbidden() {
        when(currentUser.requirePrivileged()).thenThrow(new ForbiddenException());

        assertThrows(ForbiddenException.class, () -> service.generate(null, null, null, null));
        verifyNoInteractions(auditService, businessRepository);
    }

    @Test
    @DisplayName("A range that ends before it starts is refused")
    public void testInvertedRange() {
        assertThrows(BusinessException.class, () -> service.generate(null,
                LocalDate.of(2026, 11, 10), LocalDate.of(2026, 11, 9), null));
        verifyNoInteractions(auditService);
    }

    @Test
    @DisplayName("A single day is a valid range")
    public void testSingleDay() {
        timelineIs(List.of());
        LocalDate day = LocalDate.of(2026, 11, 10);

        assertEquals(day, service.build(null, day, day, null).from());
    }

    @Test
    @DisplayName("An unknown company is a 404")
    public void testUnknownCompany() {
        when(businessRepository.findById(businessId)).thenReturn(Optional.empty());

        assertThrows(BusinessNotFoundException.class, () -> service.generate(businessId, null, null, null));
        verifyNoInteractions(auditService);
    }

    @Test
    @DisplayName("The limit is inclusive; one event more is refused with the reason")
    public void testEventLimit() {
        AuditEventResponse event = event(1, "natalia", UUID.randomUUID(), AuditAction.UPDATED);

        timelineIs(Collections.nCopies(AuditReportService.MAX_EVENTS, event));
        assertEquals(AuditReportService.MAX_EVENTS, service.build(null, null, null, null).events().size());

        timelineIs(Collections.nCopies(AuditReportService.MAX_EVENTS + 1, event));
        BusinessException refused = assertThrows(BusinessException.class,
                () -> service.build(null, null, null, null));
        assertTrue(refused.getMessage().contains("período menor"), refused.getMessage());
    }

    @Test
    @DisplayName("The report names the company and who asked, and passes the filters on")
    public void testFiltersAndHeader() {
        Business business = new Business();
        business.setName("Distribuidora Norte");
        when(businessRepository.findById(businessId)).thenReturn(Optional.of(business));
        timelineIs(List.of());
        LocalDate from = LocalDate.of(2026, 11, 1);
        LocalDate to = LocalDate.of(2026, 11, 30);

        AuditReport report = service.build(businessId, from, to, null);

        verify(auditService).getTimelineEvents(businessId, from, to, null);
        assertEquals("Distribuidora Norte", report.businessName());
        assertEquals("Natália", report.generatedBy());
        assertEquals(ZoneId.of("America/Sao_Paulo"), report.generatedAt().getZone());
    }

    @Test
    @DisplayName("Events read oldest first, and the totals count them")
    public void testOrderAndTotals() {
        UUID first = UUID.randomUUID();
        UUID second = UUID.randomUUID();
        timelineIs(List.of(
                event(4, "system", second, AuditAction.MOVED),
                event(3, "carlos", second, AuditAction.QUIZ_PASSED),
                event(2, "natalia", second, AuditAction.CREATED),
                event(1, "natalia", first, AuditAction.CREATED)));

        AuditReport report = service.build(null, null, null, null);

        assertEquals(List.of(1L, 2L, 3L, 4L), report.events().stream().map(AuditEventResponse::rev).toList());
        assertEquals(2, report.taskCount());
        assertEquals(2, report.peopleCount(), "the system is not a person");
        assertEquals(Map.of(AuditAction.CREATED, 2, AuditAction.MOVED, 1, AuditAction.QUIZ_PASSED, 1),
                report.countByAction());
        assertNull(report.businessName());
    }
}
