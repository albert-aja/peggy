package com.peggy.business.fraud.model;

import java.util.Arrays;
import java.util.Optional;

/**
 * Administrator actions on a fraud alert. Each maps to the status it moves the alert into and
 * the audit event code recorded in {@code fraud_alert_events}.
 */
public enum FraudReviewAction {
	CONFIRM_FRAUD("confirm-fraud", FraudReviewStatus.CONFIRMED_FRAUD),
	MARK_FALSE_POSITIVE("false-positive", FraudReviewStatus.FALSE_POSITIVE),
	ESCALATE("escalate", FraudReviewStatus.ESCALATED),
	REOPEN("reopen", FraudReviewStatus.PENDING);

	private final String pathSegment;
	private final FraudReviewStatus targetStatus;

	FraudReviewAction(String pathSegment, FraudReviewStatus targetStatus) {
		this.pathSegment = pathSegment;
		this.targetStatus = targetStatus;
	}

	public String getPathSegment() {
		return pathSegment;
	}

	public FraudReviewStatus getTargetStatus() {
		return targetStatus;
	}

	public static Optional<FraudReviewAction> fromPathSegment(String segment) {
		return Arrays.stream(values())
				.filter(a -> a.pathSegment.equalsIgnoreCase(segment))
				.findFirst();
	}
}
