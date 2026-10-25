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
public class QrisGenerateResponse {
	private String rawQris;
	private String merchantName;
	private String merchantCity;
	private String acquirerCode;
	private String nmid;
	private BigDecimal amount;
	private boolean isDynamic;
	private String pointOfInitiation;
	private String crc16;
	private Map<String, String> tlvTags;
}
