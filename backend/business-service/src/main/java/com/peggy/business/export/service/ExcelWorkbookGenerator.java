package com.peggy.business.export.service;

import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.transaction.entity.Transaction;
import org.springframework.stereotype.Component;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * Generates genuine, multi-sheet Microsoft Excel (.xlsx) workbooks
 * according to ECMA-376 OpenXML specification without external binary dependencies.
 */
@Component
public class ExcelWorkbookGenerator {

    private static final DateTimeFormatter DATE_FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    public byte[] generateWorkbook(StatementSummaryDto summary, List<Transaction> transactions) {
        return generateWorkbook(summary, transactions, java.time.ZoneOffset.UTC);
    }

    public byte[] generateWorkbook(StatementSummaryDto summary, List<Transaction> transactions, java.time.ZoneId zoneId) {
        java.time.ZoneId targetZone = zoneId != null ? zoneId : java.time.ZoneOffset.UTC;
        try (ByteArrayOutputStream baos = new ByteArrayOutputStream();
             ZipOutputStream zos = new ZipOutputStream(baos)) {

            // 1. [Content_Types].xml
            addZipEntry(zos, "[Content_Types].xml", buildContentTypesXml());

            // 2. _rels/.rels
            addZipEntry(zos, "_rels/.rels", buildRootRelsXml());

            // 3. xl/workbook.xml
            addZipEntry(zos, "xl/workbook.xml", buildWorkbookXml());

            // 4. xl/_rels/workbook.xml.rels
            addZipEntry(zos, "xl/_rels/workbook.xml.rels", buildWorkbookRelsXml());

            // 5. xl/styles.xml
            addZipEntry(zos, "xl/styles.xml", buildStylesXml());

            // 6. Worksheets
            addZipEntry(zos, "xl/worksheets/sheet1.xml", buildSheet1SummaryXml(summary));
            addZipEntry(zos, "xl/worksheets/sheet2.xml", buildSheet2LedgerXml(transactions, targetZone));
            addZipEntry(zos, "xl/worksheets/sheet3.xml", buildSheet3CategoryXml(summary));
            addZipEntry(zos, "xl/worksheets/sheet4.xml", buildSheet4PocketsXml(summary));

            zos.finish();
            return baos.toByteArray();
        } catch (IOException e) {
            throw new RuntimeException("Failed to generate Excel workbook", e);
        }
    }

    private void addZipEntry(ZipOutputStream zos, String entryName, String content) throws IOException {
        ZipEntry entry = new ZipEntry(entryName);
        zos.putNextEntry(entry);
        zos.write(content.getBytes(StandardCharsets.UTF_8));
        zos.closeEntry();
    }

    private String buildContentTypesXml() {
        return "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n" +
                "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">\n" +
                "  <Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>\n" +
                "  <Default Extension=\"xml\" ContentType=\"application/xml\"/>\n" +
                "  <Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>\n" +
                "  <Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>\n" +
                "  <Override PartName=\"/xl/worksheets/sheet2.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>\n" +
                "  <Override PartName=\"/xl/worksheets/sheet3.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>\n" +
                "  <Override PartName=\"/xl/worksheets/sheet4.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>\n" +
                "  <Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/>\n" +
                "</Types>";
    }

    private String buildRootRelsXml() {
        return "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n" +
                "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">\n" +
                "  <Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/>\n" +
                "</Relationships>";
    }

    private String buildWorkbookXml() {
        return "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n" +
                "<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">\n" +
                "  <sheets>\n" +
                "    <sheet name=\"Executive Summary\" sheetId=\"1\" r:id=\"rId1\"/>\n" +
                "    <sheet name=\"Transaction Ledger\" sheetId=\"2\" r:id=\"rId2\"/>\n" +
                "    <sheet name=\"Category Breakdown\" sheetId=\"3\" r:id=\"rId3\"/>\n" +
                "    <sheet name=\"Pocket Balances\" sheetId=\"4\" r:id=\"rId4\"/>\n" +
                "  </sheets>\n" +
                "</workbook>";
    }

    private String buildWorkbookRelsXml() {
        return "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n" +
                "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">\n" +
                "  <Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/>\n" +
                "  <Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet2.xml\"/>\n" +
                "  <Relationship Id=\"rId3\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet3.xml\"/>\n" +
                "  <Relationship Id=\"rId4\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet4.xml\"/>\n" +
                "  <Relationship Id=\"rId5\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>\n" +
                "</Relationships>";
    }

    private String buildStylesXml() {
        return "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n" +
                "<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">\n" +
                "  <fonts count=\"2\">\n" +
                "    <font><name val=\"Calibri\"/><sz val=\"11\"/></font>\n" +
                "    <font><b/><name val=\"Calibri\"/><sz val=\"11\"/></font>\n" +
                "  </fonts>\n" +
                "  <fills count=\"2\">\n" +
                "    <fill><patternFill patternType=\"none\"/></fill>\n" +
                "    <fill><patternFill patternType=\"gray125\"/></fill>\n" +
                "  </fills>\n" +
                "  <borders count=\"1\">\n" +
                "    <border><left/><right/><top/><bottom/><diagonal/></border>\n" +
                "  </borders>\n" +
                "  <cellStyleXfs count=\"1\">\n" +
                "    <xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\"/>\n" +
                "  </cellStyleXfs>\n" +
                "  <cellXfs count=\"2\">\n" +
                "    <xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/>\n" +
                "    <xf numFmtId=\"0\" fontId=\"1\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>\n" +
                "  </cellXfs>\n" +
                "</styleSheet>";
    }

    private String buildSheet1SummaryXml(StatementSummaryDto summary) {
        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n");
        sb.append("<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">\n");
        sb.append("  <sheetData>\n");

        int row = 1;
        sb.append(makeRow(row++, new String[]{"PEGGY FINANCIAL WORKBOOK - EXECUTIVE SUMMARY", ""}));
        sb.append(makeRow(row++, new String[]{"Statement Reference ID", summary.getStatementId()}));
        sb.append(makeRow(row++, new String[]{"Period", summary.getPeriod()}));
        sb.append(makeRow(row++, new String[]{"User ID", String.valueOf(summary.getUserId())}));
        sb.append(makeRow(row++, new String[]{"Primary Currency", summary.getPrimaryCurrency()}));
        sb.append(makeRow(row++, new String[]{"", ""}));

        sb.append(makeRow(row++, new String[]{"FINANCIAL METRIC", "VALUE (IDR)"}));
        sb.append(makeRow(row++, new String[]{"Opening Balance", String.valueOf(summary.getOpeningBalance())}));
        sb.append(makeRow(row++, new String[]{"Total Inflow (+ Income)", String.valueOf(summary.getTotalIncome())}));
        sb.append(makeRow(row++, new String[]{"Total Outflow (- Expense)", String.valueOf(summary.getTotalExpense())}));
        sb.append(makeRow(row++, new String[]{"Net Savings", String.valueOf(summary.getNetSavings())}));
        sb.append(makeRow(row++, new String[]{"Savings Rate (%)", String.valueOf(summary.getSavingsRate())}));
        sb.append(makeRow(row++, new String[]{"Closing Balance", String.valueOf(summary.getClosingBalance())}));
        sb.append(makeRow(row++, new String[]{"Total Transaction Count", String.valueOf(summary.getTransactionCount())}));
        sb.append(makeRow(row++, new String[]{"Income Transactions Count", String.valueOf(summary.getIncomeCount())}));
        sb.append(makeRow(row++, new String[]{"Expense Transactions Count", String.valueOf(summary.getExpenseCount())}));

        sb.append("  </sheetData>\n");
        sb.append("</worksheet>");
        return sb.toString();
    }

    private String buildSheet2LedgerXml(List<Transaction> transactions, java.time.ZoneId targetZone) {
        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n");
        sb.append("<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">\n");
        sb.append("  <sheetData>\n");

        int row = 1;
        sb.append(makeRow(row++, new String[]{
                "Transaction ID", "Date Time", "Description / Merchant", "Category ID",
                "Pocket ID", "Type", "Amount (IDR)", "Status", "Execution Key"
        }));

        for (Transaction tx : transactions) {
            String dateStr = tx.getTransactionTime() != null
                    ? tx.getTransactionTime().atZone(java.time.ZoneOffset.UTC).withZoneSameInstant(targetZone).format(DATE_FMT)
                    : "";
            sb.append(makeRow(row++, new String[]{
                    String.valueOf(tx.getId()),
                    dateStr,
                    tx.getMerchantName() != null ? tx.getMerchantName() : "",
                    String.valueOf(tx.getCategoryId()),
                    String.valueOf(tx.getPocketId()),
                    tx.getType() != null ? tx.getType() : "",
                    String.valueOf(tx.getAmount()),
                    tx.getStatus() != null ? tx.getStatus() : "completed",
                    tx.getExecutionKey() != null ? tx.getExecutionKey() : ""
            }));
        }

        sb.append("  </sheetData>\n");
        sb.append("</worksheet>");
        return sb.toString();
    }

    private String buildSheet3CategoryXml(StatementSummaryDto summary) {
        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n");
        sb.append("<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">\n");
        sb.append("  <sheetData>\n");

        int row = 1;
        sb.append(makeRow(row++, new String[]{"Category Name", "Total Outflow (IDR)", "Share (%)"}));

        if (summary.getCategoryBreakdown() != null) {
            java.math.BigDecimal total = summary.getTotalExpense() != null && summary.getTotalExpense().signum() > 0
                    ? summary.getTotalExpense()
                    : java.math.BigDecimal.ONE;

            for (Map.Entry<String, java.math.BigDecimal> entry : summary.getCategoryBreakdown().entrySet()) {
                java.math.BigDecimal val = entry.getValue() != null ? entry.getValue() : java.math.BigDecimal.ZERO;
                double share = val.multiply(java.math.BigDecimal.valueOf(100))
                                  .divide(total, 2, java.math.RoundingMode.HALF_UP)
                                  .doubleValue();
                sb.append(makeRow(row++, new String[]{
                        entry.getKey(),
                        String.valueOf(val),
                        String.format("%.2f%%", share)
                }));
            }
        }

        sb.append("  </sheetData>\n");
        sb.append("</worksheet>");
        return sb.toString();
    }

    private String buildSheet4PocketsXml(StatementSummaryDto summary) {
        StringBuilder sb = new StringBuilder();
        sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n");
        sb.append("<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">\n");
        sb.append("  <sheetData>\n");

        int row = 1;
        sb.append(makeRow(row++, new String[]{"Pocket Name", "Total Inflow / Balance (IDR)"}));

        if (summary.getPocketBreakdown() != null) {
            for (Map.Entry<String, java.math.BigDecimal> entry : summary.getPocketBreakdown().entrySet()) {
                sb.append(makeRow(row++, new String[]{
                        entry.getKey(),
                        String.valueOf(entry.getValue())
                }));
            }
        }

        sb.append("  </sheetData>\n");
        sb.append("</worksheet>");
        return sb.toString();
    }

    private String makeRow(int rowIndex, String[] values) {
        StringBuilder sb = new StringBuilder();
        sb.append("    <row r=\"").append(rowIndex).append("\">\n");
        char colChar = 'A';
        for (String v : values) {
            String colRef = String.valueOf(colChar++) + rowIndex;
            sb.append("      <c r=\"").append(colRef).append("\" t=\"inlineStr\"><is><t>")
              .append(escapeXml(v))
              .append("</t></is></c>\n");
        }
        sb.append("    </row>\n");
        return sb.toString();
    }

    private String escapeXml(String text) {
        if (text == null) return "";
        return text.replace("&", "&amp;")
                   .replace("<", "&lt;")
                   .replace(">", "&gt;")
                   .replace("\"", "&quot;")
                   .replace("'", "&apos;");
    }
}
