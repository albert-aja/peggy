package com.peggy.shared.events;

import com.peggy.shared.enums.TransactionType;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.Instant;

/**
 * Published by business-service when a new transaction is recorded. Consumed by event-service.
 */
public class TransactionCreatedEvent implements Serializable {

	private Long transactionId;
	private Long userId;
	private BigDecimal amount;
	private TransactionType type;
	private Instant occurredAt;

	public TransactionCreatedEvent() {
	}

	public TransactionCreatedEvent(Long transactionId, Long userId, BigDecimal amount, TransactionType type,
			Instant occurredAt) {
		this.transactionId = transactionId;
		this.userId = userId;
		this.amount = amount;
		this.type = type;
		this.occurredAt = occurredAt;
	}

	public Long getTransactionId() {
		return transactionId;
	}

	public void setTransactionId(Long transactionId) {
		this.transactionId = transactionId;
	}

	public Long getUserId() {
		return userId;
	}

	public void setUserId(Long userId) {
		this.userId = userId;
	}

	public BigDecimal getAmount() {
		return amount;
	}

	public void setAmount(BigDecimal amount) {
		this.amount = amount;
	}

	public TransactionType getType() {
		return type;
	}

	public void setType(TransactionType type) {
		this.type = type;
	}

	public Instant getOccurredAt() {
		return occurredAt;
	}

	public void setOccurredAt(Instant occurredAt) {
		this.occurredAt = occurredAt;
	}
}
