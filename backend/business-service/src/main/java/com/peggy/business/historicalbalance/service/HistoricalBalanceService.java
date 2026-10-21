package com.peggy.business.historicalbalance.service;

import com.peggy.business.historicalbalance.dto.*;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transfer.entity.Transfer;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Canonical calculation engine for historical balances, series, comparisons, and combined cash positions.
 */
public interface HistoricalBalanceService {

	/**
	 * Computes the end-of-day balance for a pocket on a specific historical date.
	 */
	HistoricalBalanceDTO getHistoricalBalance(Long userId, Long pocketId, LocalDate date);

	/**
	 * Computes a chronologically ordered time series of balances for a pocket across a date range.
	 */
	HistoricalBalanceSeriesResponseDTO getHistoricalSeries(Long userId, Long pocketId, LocalDate from, LocalDate to, String interval);

	/**
	 * Computes the combined cash balance across all authorized pockets for a user on a historical date.
	 * Groups totals by currency to guarantee currency safety.
	 */
	CombinedHistoricalBalanceDTO getCombinedHistoricalBalance(Long userId, LocalDate date);

	/**
	 * Computes a combined historical series across all pockets for a user.
	 */
	HistoricalBalanceSeriesResponseDTO getCombinedHistoricalSeries(Long userId, LocalDate from, LocalDate to, String interval);

	/**
	 * Compares the balance of a pocket between two historical dates.
	 */
	BalanceComparisonDTO compareBalances(Long userId, Long pocketId, LocalDate from, LocalDate to);

	/**
	 * Canonical financial calculation rule for a single transaction's effect on a given pocket.
	 */
	BigDecimal calculateTransactionEffect(Pocket pocket, Transaction tx);

	/**
	 * Canonical financial calculation rule for a single transfer's effect on a given pocket.
	 */
	BigDecimal calculateTransferEffect(Pocket pocket, Transfer transfer);
}
