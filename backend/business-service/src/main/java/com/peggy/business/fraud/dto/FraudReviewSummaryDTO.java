package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudReviewSummaryDTO {

	private long pendingCount;
	private long pendingHighCount;
	private long pendingMediumCount;
	private long pendingLowCount;
	private long escalatedCount;
	private long confirmedFraudCount;
	private long falsePositiveCount;

	/** falsePositive / (falsePositive + confirmedFraud) as a percentage, null when nothing reviewed yet. */
	private Double falsePositiveRatePct;

	/** Detection time of the oldest alert still PENDING, null when queue is clear. */
	private LocalDateTime oldestPendingAt;
}
