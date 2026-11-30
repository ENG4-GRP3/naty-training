package com.naty.training.services.report;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Map;
import java.util.stream.Collectors;

import org.openpdf.text.Document;
import org.openpdf.text.Element;
import org.openpdf.text.Font;
import org.openpdf.text.Image;
import org.openpdf.text.PageSize;
import org.openpdf.text.Paragraph;
import org.openpdf.text.Phrase;
import org.openpdf.text.Rectangle;
import org.openpdf.text.pdf.BaseFont;
import org.openpdf.text.pdf.PdfContentByte;
import org.openpdf.text.pdf.PdfPCell;
import org.openpdf.text.pdf.PdfPTable;
import org.openpdf.text.pdf.PdfPageEventHelper;
import org.openpdf.text.pdf.PdfTemplate;
import org.openpdf.text.pdf.PdfWriter;

import com.naty.training.dto.AuditEventResponse;
import com.naty.training.dto.AuditEventResponse.AuditAction;
import com.naty.training.services.AuditService;

/** Draws an {@link AuditReport} as a PDF. Knows nothing of Spring or the database. */
final class AuditReportPdf {

    static final String TITLE = "Relatório de Auditoria";
    static final String COVERAGE = "Este relatório cobre as alterações em tarefas e as tentativas de questionário. "
            + "Mensagens, alterações em cadastros de usuários e vídeos assistidos não são registrados na linha do "
            + "tempo. Quando um mesmo salvamento altera vários campos, apenas a mudança principal é descrita.";

    private static final String[] COLUMNS = {
            "Data/hora", "Usuário", "Empresa", "Tarefa", "Evento", "Situação", "Nota" };
    private static final float[] WIDTHS = { 11, 13, 15, 18, 28, 10, 5 };

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    private static final DateTimeFormatter MINUTE = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");
    private static final DateTimeFormatter WITH_ZONE = DateTimeFormatter.ofPattern("dd/MM/yyyy 'às' HH:mm '(UTC'xxx')'");

    private static final Color BRAND = new Color(0x5A, 0x46, 0xE0);
    private static final Color INK = new Color(0x1F, 0x29, 0x37);
    private static final Color MUTED = new Color(0x5B, 0x64, 0x72);
    private static final Color LINE = new Color(0xD9, 0xDD, 0xE5);
    private static final Color STRIPE = new Color(0xF6, 0xF7, 0xFB);

    private static final BaseFont REGULAR = font("LiberationSans-Regular.ttf");
    private static final BaseFont BOLD = font("LiberationSans-Bold.ttf");

    private AuditReportPdf() {
    }

    static byte[] render(AuditReport report) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        Document document = new Document(PageSize.A4.rotate(), 36, 36, 36, 48);
        PdfWriter writer = PdfWriter.getInstance(document, out);
        writer.setPageEvent(new Footer());
        document.addTitle(TITLE);
        document.addCreator("NatyTraining");
        document.setDocumentLanguage("pt-BR");
        document.open();

        document.add(header(report));
        document.add(summary(report));
        if (report.events().isEmpty()) {
            Paragraph none = new Paragraph("Nenhum evento encontrado para este filtro.", text(REGULAR, 11, MUTED));
            none.setSpacingBefore(24);
            none.setAlignment(Element.ALIGN_CENTER);
            document.add(none);
        } else {
            document.add(byAction(report));
            document.add(events(report));
        }
        Paragraph coverage = new Paragraph(COVERAGE, text(REGULAR, 7.5f, MUTED));
        coverage.setSpacingBefore(12);
        document.add(coverage);

        document.close();
        return out.toByteArray();
    }

    private static PdfPTable header(AuditReport report) {
        PdfPTable table = new PdfPTable(new float[] { 1, 4 });
        table.setWidthPercentage(100);

        Image logo = logo();
        logo.scaleToFit(130, 51);
        PdfPCell mark = new PdfPCell(logo);
        mark.setBorder(Rectangle.NO_BORDER);
        mark.setVerticalAlignment(Element.ALIGN_MIDDLE);
        table.addCell(mark);

        PdfPCell words = new PdfPCell();
        words.setBorder(Rectangle.NO_BORDER);
        words.setPaddingBottom(6);
        words.addElement(new Paragraph(TITLE, text(BOLD, 18, INK)));
        words.addElement(labelled("Empresa", report.businessName() == null ? "Todas as empresas"
                : report.businessName()));
        words.addElement(labelled("Período", period(report.from(), report.to())));
        words.addElement(labelled("Gerado por", report.generatedBy() + " em " + WITH_ZONE.format(report.generatedAt())));
        table.addCell(words);
        return table;
    }

    private static PdfPTable summary(AuditReport report) {
        Map<AuditAction, Integer> counts = report.countByAction();
        PdfPTable table = new PdfPTable(5);
        table.setWidthPercentage(100);
        table.setSpacingBefore(10);
        figure(table, "Eventos", report.events().size());
        figure(table, "Tarefas", report.taskCount());
        figure(table, "Usuários", report.peopleCount());
        figure(table, "Questionários aprovados", counts.getOrDefault(AuditAction.QUIZ_PASSED, 0));
        figure(table, "Questionários reprovados", counts.getOrDefault(AuditAction.QUIZ_FAILED, 0));
        return table;
    }

    private static void figure(PdfPTable table, String label, long value) {
        PdfPCell cell = new PdfPCell();
        cell.setBorderColor(LINE);
        cell.setPadding(8);
        cell.setPaddingTop(2);
        cell.addElement(new Paragraph(String.valueOf(value), text(BOLD, 16, BRAND)));
        cell.addElement(new Paragraph(label, text(REGULAR, 8, MUTED)));
        table.addCell(cell);
    }

    /** "Criação: 3 · Movimentação: 8", only the kinds that happened. */
    private static Paragraph byAction(AuditReport report) {
        String counts = report.countByAction().entrySet().stream()
                .map(entry -> actionLabel(entry.getKey()) + ": " + entry.getValue())
                .collect(Collectors.joining("  ·  "));
        Paragraph paragraph = new Paragraph(counts, text(REGULAR, 8.5f, INK));
        paragraph.setSpacingBefore(8);
        return paragraph;
    }

    private static PdfPTable events(AuditReport report) {
        PdfPTable table = new PdfPTable(WIDTHS);
        table.setWidthPercentage(100);
        table.setSpacingBefore(10);
        table.setHeaderRows(1);
        for (String column : COLUMNS) {
            PdfPCell cell = new PdfPCell(new Phrase(column, text(BOLD, 8.5f, Color.WHITE)));
            cell.setBackgroundColor(BRAND);
            cell.setBorderColor(BRAND);
            cell.setPadding(5);
            table.addCell(cell);
        }

        Font body = text(REGULAR, 8, INK);
        Font strong = text(BOLD, 8, INK);
        boolean striped = false;
        for (AuditEventResponse event : report.events()) {
            Color background = striped ? STRIPE : null;
            row(table, MINUTE.format(event.at()), body, background);
            row(table, actor(event.actor()), strong, background);
            row(table, orDash(event.business()), body, background);
            row(table, orDash(event.taskName()), body, background);
            row(table, orDash(event.description()), body, background);
            row(table, orDash(AuditService.statusLabel(event.status())), body, background);
            row(table, event.score() == null ? "" : event.score() + "%", body, background);
            striped = !striped;
        }
        return table;
    }

    private static void row(PdfPTable table, String value, Font font, Color background) {
        PdfPCell cell = new PdfPCell(new Phrase(value, font));
        cell.setBorder(Rectangle.BOTTOM);
        cell.setBorderColor(LINE);
        cell.setPadding(4);
        cell.setPaddingBottom(5);
        if (background != null) {
            cell.setBackgroundColor(background);
        }
        table.addCell(cell);
    }

    private static Paragraph labelled(String label, String value) {
        Paragraph paragraph = new Paragraph();
        paragraph.add(new Phrase(label + ": ", text(BOLD, 9, MUTED)));
        paragraph.add(new Phrase(value, text(REGULAR, 9, INK)));
        return paragraph;
    }

    static String period(LocalDate from, LocalDate to) {
        if (from == null && to == null) {
            return "Todo o histórico";
        }
        if (from == null) {
            return "até " + DAY.format(to);
        }
        if (to == null) {
            return "a partir de " + DAY.format(from);
        }
        return from.equals(to) ? DAY.format(from) : DAY.format(from) + " a " + DAY.format(to);
    }

    static String actionLabel(AuditAction action) {
        return switch (action) {
            case CREATED -> "Criação";
            case MOVED -> "Movimentação";
            case SCHEDULED -> "Agendamento";
            case STEP_COMPLETED -> "Etapa concluída";
            case STEP_REOPENED -> "Etapa reaberta";
            case CANCELLED -> "Cancelamento";
            case RESTORED -> "Reabertura";
            case UPDATED -> "Atualização";
            case DELETED -> "Exclusão";
            case ASSIGNED -> "Atribuição";
            case QUIZ_PASSED -> "Questionário aprovado";
            case QUIZ_FAILED -> "Questionário reprovado";
        };
    }

    private static String actor(String actor) {
        return AuditReport.SYSTEM_ACTOR.equals(actor) ? "Sistema" : orDash(actor);
    }

    private static String orDash(String value) {
        return value == null || value.isBlank() ? "—" : value;
    }

    private static Font text(BaseFont base, float size, Color color) {
        return new Font(base, size, Font.NORMAL, color);
    }

    /** Embedded, so accents and any name print the same wherever the PDF is opened. */
    private static BaseFont font(String file) {
        try {
            return BaseFont.createFont(file, BaseFont.IDENTITY_H, BaseFont.EMBEDDED, BaseFont.CACHED,
                    resource("/liberation/" + file), null);
        } catch (IOException ex) {
            throw new UncheckedIOException(ex);
        }
    }

    private static Image logo() {
        try {
            return Image.getInstance(resource("/report/naty-logo.png"));
        } catch (IOException ex) {
            throw new UncheckedIOException(ex);
        }
    }

    private static byte[] resource(String path) throws IOException {
        try (InputStream in = AuditReportPdf.class.getResourceAsStream(path)) {
            if (in == null) {
                throw new IOException("Missing resource " + path);
            }
            return in.readAllBytes();
        }
    }

    /** "Uso interno" and "Página 1 de 3". The total is only known when the document closes. */
    private static final class Footer extends PdfPageEventHelper {

        private static final float SIZE = 8;
        private static final float BASELINE = 24;

        private PdfTemplate total;

        @Override
        public void onOpenDocument(PdfWriter writer, Document document) {
            total = writer.getDirectContent().createTemplate(40, 12);
        }

        @Override
        public void onEndPage(PdfWriter writer, Document document) {
            PdfContentByte canvas = writer.getDirectContent();
            String page = "Página " + writer.getPageNumber() + " de ";
            float totalAt = document.right() - 20;

            canvas.saveState();
            canvas.setColorFill(MUTED);
            canvas.beginText();
            canvas.setFontAndSize(REGULAR, SIZE);
            canvas.showTextAligned(Element.ALIGN_LEFT, "NatyTraining  ·  Uso interno", document.left(), BASELINE, 0);
            canvas.showTextAligned(Element.ALIGN_RIGHT, page, totalAt, BASELINE, 0);
            canvas.endText();
            canvas.restoreState();
            canvas.addTemplate(total, totalAt, BASELINE);
        }

        @Override
        public void onCloseDocument(PdfWriter writer, Document document) {
            total.beginText();
            total.setColorFill(MUTED);
            total.setFontAndSize(REGULAR, SIZE);
            total.setTextMatrix(0, 0);
            // The page being closed was already counted
            total.showText(String.valueOf(writer.getPageNumber() - 1));
            total.endText();
        }
    }
}
