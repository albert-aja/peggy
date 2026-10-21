package com.peggy.business.rule.dto;

import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
public class DecisionLogDTO {

	private Long id;
	private Long userId;
	private Long transactionId;
	private Long ruleId;
	private BigDecimal confidenceScore;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
