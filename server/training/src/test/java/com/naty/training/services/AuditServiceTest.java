package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;

import org.hibernate.envers.RevisionType;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;
import com.naty.training.models.Business;
import com.naty.training.models.QuizAttempt;
import com.naty.training.models.Task;
import com.naty.training.models.audit.AuditRevisionEntity;

public class AuditServiceTest {

    private final AuditService service = new AuditService();
    private final UUID taskId = UUID.randomUUID();
    private final Business norte = business("Norte");
    private final Business sul = business("Sul");

    @BeforeEach
    public void setup() {
        ReflectionTestUtils.setField(service, "zone", ZoneId.of("America/Sao_Paulo"));
    }

    private static Business business(String name) {
        Business business = new Business();
        business.setId(UUID.randomUUID());
        business.setName(name);
        return business;
    }

    private static AuditRevisionEntity revision(int id, String instant) {
        AuditRevisionEntity revision = new AuditRevisionEntity();
        revision.setId(id);
        revision.setTimestamp(Instant.parse(instant).toEpochMilli());
        revision.setUsername("natalia");
        return revision;
    }

    private Object[] taskRow(int rev, Business business, String name, RevisionType type) {
        Task task = new Task(taskId, name, "", business, "", "", null, null, "pendente");
        return new Object[] { task, revision(rev, "2026-11-10T12:00:00Z"), type };
    }

    private Object[] attemptRow(int rev) {
        QuizAttempt attempt = new QuizAttempt();
        attempt.setId(UUID.randomUUID());
        attempt.setTaskId(taskId);
        attempt.setCorrectCount(4);
        attempt.setTotalCount(4);
        attempt.setScore(100);
        attempt.setPassed(true);
        return new Object[] { attempt, revision(rev, "2026-11-10T12:00:00Z"), RevisionType.ADD };
    }

    private List<AuditEventResponse> events(List<Object[]> tasks, List<Object[]> attempts, UUID businessId) {
        return service.toEvents(tasks, attempts, businessId, task -> true, attempt -> true);
    }

    @Test
    @DisplayName("A task moved to another company is not reported there as created")
    public void testCompanyChangeIsNotACreation() {
        List<Object[]> rows = List.of(
                taskRow(1, norte, "Kanban", RevisionType.ADD),
                taskRow(2, sul, "Kanban", RevisionType.MOD),
                taskRow(3, sul, "Uso do Kanban", RevisionType.MOD));

        List<AuditEventResponse> inSul = events(rows, List.of(), sul.getId());

        assertEquals(List.of(AuditAction.UPDATED, AuditAction.UPDATED),
                inSul.stream().map(AuditEventResponse::action).toList());
        assertEquals("renomeou a tarefa para \"Uso do Kanban\"", inSul.get(1).description());
        assertEquals(List.of(AuditAction.CREATED),
                events(rows, List.of(), norte.getId()).stream().map(AuditEventResponse::action).toList());
        assertEquals(3, events(rows, List.of(), null).size());
    }

    @Test
    @DisplayName("An attempt belongs to the company the task had when it was made")
    public void testAttemptFollowsTheCompanyOfItsMoment() {
        List<Object[]> tasks = List.of(
                taskRow(1, norte, "Kanban", RevisionType.ADD),
                taskRow(3, sul, "Kanban", RevisionType.MOD));
        Object[] before = attemptRow(2);
        Object[] after = attemptRow(4);
        List<Object[]> attempts = List.of(before, after);

        List<AuditEventResponse> inNorte = events(tasks, attempts, norte.getId());
        List<AuditEventResponse> inSul = events(tasks, attempts, sul.getId());

        assertEquals(List.of(1L, 2L), inNorte.stream().map(AuditEventResponse::rev).toList());
        assertEquals(List.of(3L, 4L), inSul.stream().map(AuditEventResponse::rev).toList());
    }

    @Test
    @DisplayName("Only what the caller may see becomes an event")
    public void testVisibility() {
        List<Object[]> tasks = List.<Object[]>of(taskRow(1, norte, "Kanban", RevisionType.ADD));
        List<Object[]> attempts = List.<Object[]>of(attemptRow(2));

        assertEquals(List.of(2L), service.toEvents(tasks, attempts, null, task -> false, attempt -> true)
                .stream().map(AuditEventResponse::rev).toList());
        assertEquals(List.of(1L), service.toEvents(tasks, attempts, null, task -> true, attempt -> false)
                .stream().map(AuditEventResponse::rev).toList());
    }

    @Test
    @DisplayName("Times are told in the configured zone, whatever the server runs in")
    public void testTimesAreInTheConfiguredZone() {
        Task task = new Task(taskId, "Kanban", "", norte, "", "", null, null, "pendente");
        // 01:30 UTC on the 11th is still the 10th in São Paulo
        List<Object[]> rows = List.<Object[]>of(
                new Object[] { task, revision(1, "2026-11-11T01:30:00Z"), RevisionType.ADD });

        assertEquals(LocalDateTime.of(2026, 11, 10, 22, 30), events(rows, List.of(), null).get(0).at());
    }

    @Test
    @DisplayName("A quiz event says how the attempt went, in Portuguese")
    public void testQuizDescription() {
        assertEquals("respondeu o questionário e acertou 4 de 5 (80%): aprovado",
                AuditService.quizDescription(4, 5, 80, true));
        assertEquals("respondeu o questionário e acertou 7 de 10 (70%): reprovado",
                AuditService.quizDescription(7, 10, 70, false));
    }

    @Test
    @DisplayName("A change of the quiz video is labelled on the timeline")
    public void testVideoChange() {
        String a = "https://www.youtube.com/watch?v=aqz-KE-bpKQ";
        String b = "https://www.youtube.com/watch?v=YE7VzlLtp-4";

        assertNull(AuditService.videoChange(null, null));
        assertNull(AuditService.videoChange(a, a));
        assertEquals("adicionou um vídeo ao questionário", AuditService.videoChange(null, a));
        assertEquals("trocou o vídeo do questionário", AuditService.videoChange(a, b));
        assertEquals("removeu o vídeo do questionário", AuditService.videoChange(a, null));
    }
}
