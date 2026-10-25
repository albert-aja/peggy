package com.peggy.business.simulator.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class QrisGenerateRequest {
	private String merchantName;
	private String merchantCity;
	private String acquirerCode;     // BCA, MANDIRI, GOPAY, SHOPEEPAY, NOBU
	private String nmid;
	private BigDecimal amount;       // Optional for static QR, required for dynamic QR
	private String postalCode;
	private Boolean dynamic;         // true = Point of Initiation 12 (Dynamic), false = 11 (Static)
	private String billNumber;
	private String terminalId;
}
