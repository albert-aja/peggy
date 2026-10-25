package com.peggy.business.simulator;

import com.peggy.business.simulator.model.BankWebhookEmitRequest;
import com.peggy.business.simulator.model.QrisGenerateRequest;
import com.peggy.business.simulator.model.QrisGenerateResponse;
import com.peggy.business.simulator.model.SimulatedBankEvent;
import com.peggy.business.simulator.service.MockBankingSimulatorService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class MockBankingSimulatorTest {

    private MockBankingSimulatorService simulatorService;

    @BeforeEach
    void setUp() {
        simulatorService = new MockBankingSimulatorService();
    }

    @Test
    @DisplayName("Should generate valid EMVCo QRIS payload with Tag 63 CRC16")
    void testGenerateQrisPayload() {
        QrisGenerateRequest req = QrisGenerateRequest.builder()
                .merchantName("INDOMARET SUDIRMAN")
                .merchantCity("JAKARTA")
                .acquirerCode("BCA")
                .nmid("ID1020000000001")
                .amount(new BigDecimal("45000"))
                .dynamic(true)
                .build();

        QrisGenerateResponse resp = simulatorService.generateQris(req);

        assertNotNull(resp);
        assertNotNull(resp.getRawQris());
        assertTrue(resp.getRawQris().startsWith("000201010212"));
        assertTrue(resp.getRawQris().contains("5802ID"));
        assertTrue(resp.getRawQris().contains("5303360"));
        assertTrue(resp.getRawQris().contains("540845000.00") || resp.getRawQris().contains("45000"));
        assertTrue(resp.getRawQris().contains("6304"));
        assertNotNull(resp.getCrc16());
        assertEquals(4, resp.getCrc16().length());
        assertTrue(resp.getRawQris().endsWith(resp.getCrc16()));
        assertFalse(resp.getTlvTags().isEmpty());
    }

    @Test
    @DisplayName("Should emit bank webhook and format SMS/Push notification")
    void testEmitWebhook() {
        BankWebhookEmitRequest req = BankWebhookEmitRequest.builder()
                .bankCode("BCA")
                .accountNumber("1234567890")
                .transactionType("TRANSFER_IN")
                .amount(new BigDecimal("15000000"))
                .merchantOrParty("PT TECH INDONESIA")
                .channel("PUSH_NOTIFICATION")
                .referenceNumber("TRX-TEST-001")
                .build();

        SimulatedBankEvent event = simulatorService.emitBankWebhook(req);

        assertNotNull(event);
        assertEquals("BCA", event.getBankCode());
        assertEquals("DELIVERED", event.getStatus());
        assertNotNull(event.getFormattedNotification());
        assertTrue(event.getFormattedNotification().contains("m-BCA:"));
        assertTrue(event.getFormattedNotification().contains("CR"));
        assertTrue(event.getFormattedNotification().contains("PT TECH INDONESIA"));

        List<SimulatedBankEvent> history = simulatorService.getEventHistory("ALL");
        assertFalse(history.isEmpty());
        assertEquals(event.getId(), history.get(0).getId());
    }

    @Test
    @DisplayName("Should simulate QRIS payment event")
    void testSimulateQrisPayment() {
        QrisGenerateRequest req = QrisGenerateRequest.builder()
                .merchantName("KOPI KENANGAN")
                .merchantCity("JAKARTA")
                .acquirerCode("GOPAY")
                .amount(new BigDecimal("22000"))
                .dynamic(true)
                .build();

        SimulatedBankEvent event = simulatorService.simulateQrisPayment(req);
        assertNotNull(event);
        assertEquals("QRIS_PAYMENT", event.getEventType());
        assertEquals("GOPAY", event.getBankCode());
        assertNotNull(event.getPayload().get("rawQris"));
    }

    @Test
    @DisplayName("Should provide default template list")
    void testTemplates() {
        List<Map<String, Object>> templates = simulatorService.getSimulatorTemplates();
        assertNotNull(templates);
        assertFalse(templates.isEmpty());
        assertTrue(templates.stream().anyMatch(t -> "BCA".equals(t.get("bankCode"))));
    }
}
