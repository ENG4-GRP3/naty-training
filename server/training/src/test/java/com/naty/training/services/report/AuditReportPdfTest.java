package com.naty.training.services.report;

import static org.junit.jupiter.api.Assertions.*;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.stream.IntStream;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;

public class AuditReportPdfTest {

    private static final ZonedDateTime NOW =
            ZonedDateTime.of(2026, 11, 30, 14, 5, 0, 0, ZoneId.of("America/Sao_Paulo"));

    private static AuditEventResponse event(int rev, AuditAction action, String description, Integer score) {
        return new AuditEventResponse("task:" + rev, rev, LocalDateTime.of(2026, 11, 10, 9, 30).plusMinutes(rev),
                "Conceição", UUID.randomUUID(), "Operação do Caixa", UUID.randomUUID(), "Distribuidora São João",
                "Suporte", "em treinamento", action, description, score);
    }

    private static AuditReport report(List<AuditEventResponse> events) {
        return new AuditReport(NOW, "Natália", null, null, null, events);
    }

    /** Page texts with whitespace collapsed: cells wrap, and the extractor keeps the line breaks. */
    private static List<String> pages(byte[] pdf) throws IOException {
        PdfReader reader = new PdfReader(pdf);
        try {
            PdfTextExtractor extractor = new PdfTextExtractor(reader);
            List<String> pages = new ArrayList<>();
            for (int page = 1; page <= reader.getNumberOfPages(); page++) {
                pages.add(extractor.getTextFromPage(page).replaceAll("\\s+", " "));
            }
            return pages;
        } finally {
            reader.close();
        }
    }

    @Test
    @DisplayName("The report has its header, its totals and every event, accents included")
    public void testContent() throws IOException {
        byte[] pdf = AuditReportPdf.render(report(List.of(
                event(1, AuditAction.CREATED, "criou a tarefa", null),
                event(2, AuditAction.QUIZ_FAILED,
                        "respondeu o questionário e acertou 2 de 4 (50%): reprovado", 50))));

        assertEquals("%PDF", new String(pdf, 0, 4, StandardCharsets.US_ASCII));
        List<String> pages = pages(pdf);
        assertEquals(1, pages.size());
        for (String expected : List.of("Relatório de Auditoria", "Todas as empresas", "Todo o histórico",
                "Natália", "30/11/2026 às 14:05 (UTC-03:00)", "Conceição", "Operação do Caixa",
                "10/11/2026 09:31", "criou a tarefa", "Em Treinamento", "50%", "Questionário reprovado: 1",
                "Uso interno")) {
            assertTrue(pages.get(0).contains(expected), () -> expected + " is missing from: " + pages.get(0));
        }
    }

    @Test
    @DisplayName("A long report repeats the table header on every page")
    public void testManyPages() throws IOException {
        byte[] pdf = AuditReportPdf.render(report(IntStream.rangeClosed(1, 500)
                .mapToObj(rev -> event(rev, AuditAction.UPDATED, "evento " + rev + ".", null)).toList()));

        List<String> pages = pages(pdf);
        assertTrue(pages.size() > 5, "pages: " + pages.size());
        // The last page may hold only the coverage note
        for (String page : pages.subList(0, pages.size() - 1)) {
            assertTrue(page.contains("Data/hora"), page);
        }
        String all = String.join(" ", pages);
        for (int rev = 1; rev <= 500; rev++) {
            assertTrue(all.contains("evento " + rev + "."), "event " + rev + " is missing");
        }
        assertTrue(pages.get(0).contains("Página 1 de"), pages.get(0));
        assertTrue(pages.get(0).contains(String.valueOf(pages.size())), "the total page count is missing");
    }

    @Test
    @DisplayName("A report with no events says so")
    public void testEmpty() throws IOException {
        List<String> pages = pages(AuditReportPdf.render(report(List.of())));

        assertEquals(1, pages.size());
        assertTrue(pages.get(0).contains("Nenhum evento encontrado"), pages.get(0));
        assertFalse(pages.get(0).contains("Data/hora"), pages.get(0));
    }

    @Test
    @DisplayName("An event missing its company, task or status still prints")
    public void testMissingFields() {
        AuditEventResponse bare = new AuditEventResponse("quiz:1", 1, LocalDateTime.of(2026, 11, 10, 9, 0),
                "system", null, null, null, null, null, null, AuditAction.QUIZ_PASSED, null, null);

        assertDoesNotThrow(() -> AuditReportPdf.render(report(List.of(bare))));
    }

    @Test
    @DisplayName("Reports can be drawn at the same time: the embedded fonts are shared")
    public void testConcurrentRendering() {
        List<Integer> sizes = IntStream.range(0, 24).parallel()
                .mapToObj(i -> AuditReportPdf.render(report(IntStream.rangeClosed(1, 60)
                        .mapToObj(rev -> event(rev, AuditAction.MOVED, "moveu para Concluído", null)).toList())))
                .map(pdf -> {
                    try {
                        assertTrue(pages(pdf).get(0).contains("moveu para Concluído"));
                    } catch (IOException ex) {
                        fail(ex);
                    }
                    return pdf.length;
                })
                .toList();

        assertEquals(24, sizes.size());
    }

    @Test
    @DisplayName("The period is written as people read it")
    public void testPeriod() {
        LocalDate first = LocalDate.of(2026, 11, 1);
        LocalDate last = LocalDate.of(2026, 11, 30);

        assertEquals("Todo o histórico", AuditReportPdf.period(null, null));
        assertEquals("01/11/2026 a 30/11/2026", AuditReportPdf.period(first, last));
        assertEquals("01/11/2026", AuditReportPdf.period(first, first));
        assertEquals("a partir de 01/11/2026", AuditReportPdf.period(first, null));
        assertEquals("até 30/11/2026", AuditReportPdf.period(null, last));
    }
}
