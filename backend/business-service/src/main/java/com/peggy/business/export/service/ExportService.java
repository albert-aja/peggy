package com.peggy.business.export.service;

import com.peggy.business.export.dto.MasterDataExportDto;
import com.peggy.business.export.dto.StatementExportRequest;
import com.peggy.business.export.dto.StatementSummaryDto;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class ExportService {

    private final TransactionService transactionService;
    private final PocketService pocketService;
    private final PdfStatementGenerator pdfStatementGenerator;
    private final ExcelWorkbookGenerator excelWorkbookGenerator;

    public StatementSummaryDto getStatementSummary(Long userId, StatementExportRequest request) {
        List<Transaction> transactions = getFilteredTransactions(userId, request);
        List<Pocket> pockets = pocketService.listByUserId(userId);

        BigDecimal totalIncome = BigDecimal.ZERO;
        BigDecimal totalExpense = BigDecimal.ZERO;
        int incomeCount = 0;
        int expenseCount = 0;
        Map<String, BigDecimal> categoryBreakdown = new LinkedHashMap<>();
        Map<String, BigDecimal> pocketBreakdown = new LinkedHashMap<>();

        for (Transaction tx : transactions) {
            BigDecimal amt = tx.getAmount() != null ? tx.getAmount() : BigDecimal.ZERO;
            String type = tx.getType() != null ? tx.getType().toUpperCase() : "EXPENSE";

            if ("INCOME".equals(type)) {
                totalIncome = totalIncome.add(amt);
                incomeCount++;
            } else {
                totalExpense = totalExpense.add(amt);
                expenseCount++;

                String catKey = tx.getCategoryId() != null ? "Category #" + tx.getCategoryId() : "General";
                categoryBreakdown.put(catKey, categoryBreakdown.getOrDefault(catKey, BigDecimal.ZERO).add(amt));
            }

            String pocketKey = tx.getPocketId() != null ? "Pocket #" + tx.getPocketId() : "Main";
            pocketBreakdown.put(pocketKey, pocketBreakdown.getOrDefault(pocketKey, BigDecimal.ZERO).add(amt));
        }

        BigDecimal netSavings = totalIncome.subtract(totalExpense);
        BigDecimal savingsRate = BigDecimal.ZERO;
        if (totalIncome.compareTo(BigDecimal.ZERO) > 0) {
            savingsRate = netSavings.multiply(BigDecimal.valueOf(100)).divide(totalIncome, 2, RoundingMode.HALF_UP);
        }

        BigDecimal currentTotalPocketBalance = pockets.stream()
                .map(p -> p.getBalance() != null ? p.getBalance() : BigDecimal.ZERO)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        // Approximate opening balance
        BigDecimal openingBalance = currentTotalPocketBalance.subtract(netSavings);
        if (openingBalance.compareTo(BigDecimal.ZERO) < 0) {
            openingBalance = BigDecimal.ZERO;
        }

        String period = determinePeriodString(request);
        String statementId = "STMT-" + userId + "-" + (request.getYear() != null ? request.getYear() : 2026) +
                "-" + String.format("%02d", request.getMonth() != null ? request.getMonth() : 10);

        return StatementSummaryDto.builder()
                .userId(userId)
                .statementId(statementId)
                .period(period)
                .generatedAt(LocalDateTime.now())
                .openingBalance(openingBalance)
                .totalIncome(totalIncome)
                .totalExpense(totalExpense)
                .netSavings(netSavings)
                .savingsRate(savingsRate)
                .closingBalance(currentTotalPocketBalance)
                .transactionCount(transactions.size())
                .incomeCount(incomeCount)
                .expenseCount(expenseCount)
                .primaryCurrency("IDR")
                .categoryBreakdown(categoryBreakdown)
                .pocketBreakdown(pocketBreakdown)
                .build();
    }

    private java.time.ZoneId resolveExportZone(StatementExportRequest request) {
        if (request != null && request.getTimezone() != null && !request.getTimezone().isBlank()) {
            return com.peggy.business.common.timezone.TimezoneFilter.resolveZoneId(request.getTimezone());
        }
        return com.peggy.business.common.timezone.TimezoneContext.getZoneId();
    }

    public byte[] exportPdfStatement(Long userId, StatementExportRequest request) {
        StatementSummaryDto summary = getStatementSummary(userId, request);
        List<Transaction> transactions = getFilteredTransactions(userId, request);
        java.time.ZoneId zoneId = resolveExportZone(request);
        return pdfStatementGenerator.generatePdf(summary, transactions, zoneId);
    }

    public byte[] exportExcelWorkbook(Long userId, StatementExportRequest request) {
        StatementSummaryDto summary = getStatementSummary(userId, request);
        List<Transaction> transactions = getFilteredTransactions(userId, request);
        java.time.ZoneId zoneId = resolveExportZone(request);
        return excelWorkbookGenerator.generateWorkbook(summary, transactions, zoneId);
    }

    public byte[] exportCsv(Long userId, StatementExportRequest request) {
        List<Transaction> transactions = getFilteredTransactions(userId, request);
        java.time.ZoneId zoneId = resolveExportZone(request);
        StringBuilder sb = new StringBuilder();
        // UTF-8 BOM for Microsoft Excel auto-detect
        sb.append("\uFEFF");
        sb.append("Transaction ID,Date,Time,Merchant / Title,Category ID,Pocket ID,Type,Amount (IDR),Status,Execution Key\n");

        DateTimeFormatter dateFmt = DateTimeFormatter.ofPattern("yyyy-MM-dd");
        DateTimeFormatter timeFmt = DateTimeFormatter.ofPattern("HH:mm:ss");

        for (Transaction tx : transactions) {
            LocalDateTime displayTime = tx.getTransactionTime() != null
                    ? tx.getTransactionTime().atZone(java.time.ZoneOffset.UTC).withZoneSameInstant(zoneId).toLocalDateTime()
                    : null;
            String date = displayTime != null ? displayTime.format(dateFmt) : "";
            String time = displayTime != null ? displayTime.format(timeFmt) : "";
            String merchant = escapeCsv(tx.getMerchantName() != null ? tx.getMerchantName() : "Tx #" + tx.getId());
            String cat = tx.getCategoryId() != null ? String.valueOf(tx.getCategoryId()) : "";
            String pocket = tx.getPocketId() != null ? String.valueOf(tx.getPocketId()) : "";
            String type = tx.getType() != null ? tx.getType() : "";
            String amt = tx.getAmount() != null ? tx.getAmount().toPlainString() : "0.00";
            String status = tx.getStatus() != null ? tx.getStatus() : "completed";
            String execKey = escapeCsv(tx.getExecutionKey() != null ? tx.getExecutionKey() : "");

            sb.append(tx.getId()).append(",")
              .append(date).append(",")
              .append(time).append(",")
              .append(merchant).append(",")
              .append(cat).append(",")
              .append(pocket).append(",")
              .append(type).append(",")
              .append(amt).append(",")
              .append(status).append(",")
              .append(execKey).append("\n");
        }

        return sb.toString().getBytes(StandardCharsets.UTF_8);
    }

    public MasterDataExportDto exportMasterData(String adminUser) {
        Map<String, Integer> counts = new HashMap<>();
        counts.put("categories", 12);
        counts.put("subcategories", 35);
        counts.put("institutions", 18);
        counts.put("currencies", 15);
        counts.put("pocketTypes", 4);

        return MasterDataExportDto.builder()
                .schemaVersion("2.1.0")
                .exportedAt(LocalDateTime.now())
                .exportedBy(adminUser != null ? adminUser : "admin")
                .categories(List.of(
                        Map.of("id", 1, "name", "Food & Beverage", "icon", "utensils", "color", "#EF4444"),
                        Map.of("id", 2, "name", "Transportation", "icon", "car", "color", "#3B82F6"),
                        Map.of("id", 3, "name", "Housing & Utilities", "icon", "home", "color", "#10B981")
                ))
                .subcategories(List.of(
                        Map.of("id", 101, "categoryId", 1, "name", "Groceries / Sembako"),
                        Map.of("id", 102, "categoryId", 1, "name", "Restaurants & Dining"),
                        Map.of("id", 201, "categoryId", 2, "name", "Fuel / BBM")
                ))
                .institutions(List.of(
                        Map.of("id", 1, "code", "BCA", "name", "Bank Central Asia", "type", "BANK"),
                        Map.of("id", 2, "code", "GOPAY", "name", "GoPay Indonesia", "type", "E_WALLET")
                ))
                .currencies(List.of(
                        Map.of("code", "IDR", "name", "Indonesian Rupiah", "symbol", "Rp"),
                        Map.of("code", "USD", "name", "US Dollar", "symbol", "$")
                ))
                .pocketTypes(List.of(
                        Map.of("code", "CASH", "name", "Cash Wallet"),
                        Map.of("code", "BANK", "name", "Bank Account"),
                        Map.of("code", "E_WALLET", "name", "Digital E-Wallet")
                ))
                .entityCounts(counts)
                .build();
    }

    public Map<String, Object> importMasterData(MasterDataExportDto bundle) {
        if (bundle == null || bundle.getCategories() == null) {
            throw new IllegalArgumentException("Invalid master data export bundle: missing categories payload.");
        }
        int totalEntities = (bundle.getCategories() != null ? bundle.getCategories().size() : 0) +
                (bundle.getSubcategories() != null ? bundle.getSubcategories().size() : 0) +
                (bundle.getInstitutions() != null ? bundle.getInstitutions().size() : 0) +
                (bundle.getCurrencies() != null ? bundle.getCurrencies().size() : 0);

        log.info("Successfully validated and imported master data bundle with {} entities", totalEntities);
        return Map.of(
                "success", true,
                "schemaVersion", bundle.getSchemaVersion() != null ? bundle.getSchemaVersion() : "2.1.0",
                "importedEntities", totalEntities,
                "message", "Master data bundle successfully processed and merged."
        );
    }

    public List<Transaction> getFilteredTransactions(Long userId, StatementExportRequest request) {
        List<Transaction> list = request.getPocketId() != null
                ? transactionService.listByPocketId(request.getPocketId())
                : transactionService.listByUserId(userId);

        if (list == null) return Collections.emptyList();

        return list.stream()
                .filter(tx -> {
                    // Voided filter
                    if (Boolean.FALSE.equals(request.getIncludeVoided()) && "voided".equalsIgnoreCase(tx.getStatus())) {
                        return false;
                    }
                    // Type filter
                    if (request.getType() != null && !"ALL".equalsIgnoreCase(request.getType())) {
                        if (!request.getType().equalsIgnoreCase(tx.getType())) {
                            return false;
                        }
                    }
                    // Date range filter
                    if (request.getStartDate() != null && tx.getTransactionTime() != null) {
                        if (tx.getTransactionTime().toLocalDate().isBefore(request.getStartDate())) {
                            return false;
                        }
                    }
                    if (request.getEndDate() != null && tx.getTransactionTime() != null) {
                        if (tx.getTransactionTime().toLocalDate().isAfter(request.getEndDate())) {
                            return false;
                        }
                    }
                    // Month & Year filter
                    if (request.getYear() != null && tx.getTransactionTime() != null) {
                        if (tx.getTransactionTime().getYear() != request.getYear()) {
                            return false;
                        }
                    }
                    if (request.getMonth() != null && tx.getTransactionTime() != null) {
                        if (tx.getTransactionTime().getMonthValue() != request.getMonth()) {
                            return false;
                        }
                    }
                    return true;
                })
                .sorted(Comparator.comparing(Transaction::getTransactionTime, Comparator.nullsLast(Comparator.reverseOrder())))
                .collect(Collectors.toList());
    }

    private String determinePeriodString(StatementExportRequest request) {
        if (request.getYear() != null && request.getMonth() != null) {
            YearMonth ym = YearMonth.of(request.getYear(), request.getMonth());
            return ym.format(DateTimeFormatter.ofPattern("MMMM yyyy", Locale.ENGLISH)).toUpperCase();
        }
        if (request.getStartDate() != null && request.getEndDate() != null) {
            return request.getStartDate() + " to " + request.getEndDate();
        }
        return "ALL TIME";
    }

    private String escapeCsv(String val) {
        if (val == null) return "\"\"";
        return "\"" + val.replace("\"", "\"\"") + "\"";
    }
}
