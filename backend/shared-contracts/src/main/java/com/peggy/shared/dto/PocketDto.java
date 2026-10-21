package com.peggy.shared.dto;

import java.math.BigDecimal;

/**
 * Pocket representation shared across services via Dubbo/Feign clients.
 */
public class PocketDto {

	private Long id;
	private Long userId;
	private String name;
	private BigDecimal balance;

	public PocketDto() {
	}

	public PocketDto(Long id, Long userId, String name, BigDecimal balance) {
		this.id = id;
		this.userId = userId;
		this.name = name;
		this.balance = balance;
	}

	public Long getId() {
		return id;
	}

	public void setId(Long id) {
		this.id = id;
	}

	public Long getUserId() {
		return userId;
	}

	public void setUserId(Long userId) {
		this.userId = userId;
	}

	public String getName() {
		return name;
	}

	public void setName(String name) {
		this.name = name;
	}

	public BigDecimal getBalance() {
		return balance;
	}

	public void setBalance(BigDecimal balance) {
		this.balance = balance;
	}
}
