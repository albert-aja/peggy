package com.peggy.business.historicalbalance.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.List;

/**
 * Encapsulates the combined total and individual pocket balances for a single currency.
 * Guarantees that amounts across distinct currencies are never mathematically summed without conversion.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CurrencyBalanceDTO {

	private String currency;
	private BigDecimal totalBalance;
	private List<HistoricalBalanceDTO> pocketBalances;
}
