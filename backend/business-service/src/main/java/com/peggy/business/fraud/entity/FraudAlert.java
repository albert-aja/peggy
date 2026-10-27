package com.peggy.business.fraud.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * A behavioural fraud alert raised on a user's device by the mobile FraudDetectionService and
 * uploaded (metadata only) for administrative review. Verdicts are advisory: they never move money
 * or alter ledger entries.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(callSuper = true)
@TableName("fraud_alerts")
public class FraudAlert extends BaseEntity {

	private Long userId;
	private String clientAlertId;
	private String transactionRef;
	private String title;
	private BigDecimal amount;
	private String riskLevel;     // LOW, MEDIUM, HIGH
	private Integer riskScore;    // 0..100
	private String signals;       // JSON array [{code, points, message}]
	private String reasons;       // JSON array of strings
	private LocalDateTime detectedAt;
	private String reviewStatus;  // PENDING, CONFIRMED_FRAUD, FALSE_POSITIVE, ESCALATED
	private String reviewedBy;
	private LocalDateTime reviewedAt;
	private String reviewNote;
}
