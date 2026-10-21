package com.peggy.shared.events;

import java.io.Serializable;
import java.time.Instant;

/**
 * Published by base-service when a new user is created. Consumed by event-service.
 */
public class UserCreatedEvent implements Serializable {

	private Long userId;
	private String username;
	private String email;
	private Instant occurredAt;

	public UserCreatedEvent() {
	}

	public UserCreatedEvent(Long userId, String username, String email, Instant occurredAt) {
		this.userId = userId;
		this.username = username;
		this.email = email;
		this.occurredAt = occurredAt;
	}

	public Long getUserId() {
		return userId;
	}

	public void setUserId(Long userId) {
		this.userId = userId;
	}

	public String getUsername() {
		return username;
	}

	public void setUsername(String username) {
		this.username = username;
	}

	public String getEmail() {
		return email;
	}

	public void setEmail(String email) {
		this.email = email;
	}

	public Instant getOccurredAt() {
		return occurredAt;
	}

	public void setOccurredAt(Instant occurredAt) {
		this.occurredAt = occurredAt;
	}
}
