package com.peggy.business.historicalbalance.dto;

/**
 * Historical balance coverage status indicating the confidence and completeness
 * of the calculated balance.
 */
public enum HistoricalCoverageStatus {
	/**
	 * Balance is backed by an established opening balance and complete recorded transaction ledger.
	 */
	COMPLETE,

	/**
	 * Balance is reconstructed from available transaction history, but no opening balance exists before this date.
	 */
	RECONSTRUCTED_PARTIAL,

	/**
	 * Date requested precedes any known record or pocket creation date; no authoritative financial data exists.
	 */
	UNAVAILABLE
}
