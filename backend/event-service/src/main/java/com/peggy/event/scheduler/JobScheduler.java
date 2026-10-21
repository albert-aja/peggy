package com.peggy.event.scheduler;

import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Placeholder scheduled jobs (e.g. recurring transaction triggers, digest emails).
 */
@Component
public class JobScheduler {

	@Scheduled(cron = "0 0 * * * *")
	public void hourlyTick() {
		// scheduled work to be implemented
	}
}
