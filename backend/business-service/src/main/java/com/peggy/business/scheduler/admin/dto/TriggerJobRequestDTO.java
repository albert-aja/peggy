package com.peggy.business.scheduler.admin.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Map;

/**
 * Request payload for manual scheduler trigger from admin console.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TriggerJobRequestDTO {

	/**
	 * Force execution even if idempotency lock exists or scheduler is paused.
	 */
	@Builder.Default
	private Boolean force = false;

	/**
	 * Optional target date (e.g. "2026-10-22" for daily balance snapshot rebuilds).
	 */
	private String targetDate;

	/**
	 * Optional target period month (e.g. "2026-09" for monthly email digest generation).
	 */
	private String targetMonth;

	/**
	 * Optional single entity or rule ID to process.
	 */
	private Long targetId;

	/**
	 * Optional flag for dry-run simulation without persistent DB mutations.
	 */
	@Builder.Default
	private Boolean dryRun = false;

	/**
	 * Additional arbitrary parameters passed to custom jobs.
	 */
	private Map<String, Object> parameters;
}
