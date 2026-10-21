package com.peggy.business.historicalbalance.scheduler;

import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.LocalDate;

/**
 * Scheduled job generating end-of-day balance snapshots for all active pockets.
 * Runs daily at 01:00 AM for the previous business day.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class DailyBalanceSnapshotScheduler {

	private final BalanceSnapshotService snapshotService;

	@Scheduled(cron = "0 0 1 * * ?")
	public void runDailySnapshotGeneration() {
		LocalDate yesterday = LocalDate.now().minusDays(1);
		log.info("Starting scheduled daily balance snapshot generation for date: {}", yesterday);
		try {
			snapshotService.generateDailySnapshotsForDate(yesterday);
			log.info("Finished scheduled daily balance snapshot generation for date: {}", yesterday);
		} catch (Exception e) {
			log.error("Failed scheduled daily balance snapshot generation for date: {}", yesterday, e);
		}
	}
}
