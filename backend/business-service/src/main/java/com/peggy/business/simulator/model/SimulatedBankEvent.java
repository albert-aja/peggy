package com.peggy.business.simulator.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SimulatedBankEvent {
	private String id;
	private String eventType; // WEBHOOK_PUSH, QRIS_TRANSACTION, TRANSFER_IN, TRANSFER_OUT
	private String bankCode;  // BCA, MANDIRI, BRI, BNI, GOPAY, OVO, DANA
	private String accountNumber;
	private BigDecimal amount;
	private String merchantOrParty;
	private String referenceNumber;
	private String formattedNotification;
	private String status;    // DELIVERED, PROCESSED, REPLAYED
	private int responseCode;
	private long latencyMs;
	private Map<String, Object> payload;
	private LocalDateTime timestamp;
}
