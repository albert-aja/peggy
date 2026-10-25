package com.peggy.business.simulator.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BankWebhookEmitRequest {
	private String bankCode;         // BCA, MANDIRI, BRI, BNI, GOPAY, OVO, DANA
	private String accountNumber;
	private String transactionType;   // TRANSFER_IN, TRANSFER_OUT, QRIS_PAYMENT, TOPUP, BILL_PAYMENT
	private BigDecimal amount;
	private String merchantOrParty;
	private String referenceNumber;
	private String destinationUrl;   // Optional webhook target endpoint
	private String channel;          // PUSH_NOTIFICATION, SMS, WEBHOOK
}
