package com.peggy.business.fraud.model;

/**
 * Review lifecycle of a behavioural fraud alert. All states are advisory markers - none of them
 * moves money, blocks a user, or changes a ledger entry.
 */
public enum FraudReviewStatus {
	/** Awaiting reviewer attention (initial state, also the state after REOPEN). */
	PENDING,
	/** Reviewer judged the activity genuinely suspicious. */
	CONFIRMED_FRAUD,
	/** Reviewer judged the detector wrong; activity is legitimate. */
	FALSE_POSITIVE,
	/** Needs a second opinion; stays in the active queue. */
	ESCALATED;

	/** Statuses that count as "still needs a decision". */
	public boolean isActiveQueue() {
		return this == PENDING || this == ESCALATED;
	}

	/** Statuses that count as a final decision. */
	public boolean isFinalVerdict() {
		return this == CONFIRMED_FRAUD || this == FALSE_POSITIVE;
	}
}
