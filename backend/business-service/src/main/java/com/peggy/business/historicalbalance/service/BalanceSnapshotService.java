package com.peggy.business.historicalbalance.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.historicalbalance.dto.AdminHistoricalBalanceOverviewDTO;
import com.peggy.business.historicalbalance.dto.HistoricalBalanceJobDTO;
import com.peggy.business.historicalbalance.entity.PocketBalanceSnapshot;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Service managing daily balance snapshots and chronological reconstruction.
 */
public interface BalanceSnapshotService extends IService<PocketBalanceSnapshot> {

	/**
	 * Finds the nearest valid (non-stale) snapshot for a pocket at or before the given date.
	 */
	Optional<PocketBalanceSnapshot> findNearestValidSnapshot(Long pocketId, LocalDate date);

	/**
	 * Invalidates snapshots at or after the earliest affected date by marking them stale.
	 */
	void invalidateSnapshots(Long pocketId, LocalDate earliestDate);

	/**
	 * Queues or immediately executes snapshot reconstruction for a pocket over a date range.
	 */
	HistoricalBalanceJobDTO triggerRebuild(Long userId, Long pocketId, LocalDate fromDate, LocalDate toDate);

	/**
	 * Generates end-of-day snapshots for all eligible pockets for a given date. Idempotent.
	 */
	void generateDailySnapshotsForDate(LocalDate date);

	/**
	 * Checks if a pocket has pending reconstruction jobs or stale snapshots.
	 */
	boolean hasPendingReconstruction(Long pocketId);

	/**
	 * Rebuilds snapshots for a pocket and date range.
	 */
	void rebuildPocketSnapshots(Long userId, Long pocketId, LocalDate fromDate, LocalDate toDate, Long jobId);

	/**
	 * Admin overview metrics.
	 */
	AdminHistoricalBalanceOverviewDTO getAdminOverview();

	/**
	 * List recent jobs for admin monitoring.
	 */
	List<HistoricalBalanceJobDTO> listRecentJobs(int limit);
}
