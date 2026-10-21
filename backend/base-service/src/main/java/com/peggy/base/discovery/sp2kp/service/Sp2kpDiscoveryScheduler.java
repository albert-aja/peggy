package com.peggy.base.discovery.sp2kp.service;

import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.StartRunRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Optional scheduled job for recurring passive asset discovery and catalog comparison.
 * Disabled by default; activated when sp2kp.discovery.schedule-enabled is true.
 */
@Slf4j
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "sp2kp.discovery.schedule-enabled", havingValue = "true")
public class Sp2kpDiscoveryScheduler {

	private final Sp2kpDiscoveryProperties properties;
	private final Sp2kpCatalogService catalogService;

	/**
	 * Runs a scheduled passive discovery crawl (e.g. daily at 02:00 WIB).
	 * Never triggers active probing.
	 */
	@Scheduled(cron = "${sp2kp.discovery.schedule-cron:0 0 2 * * ?}")
	public void runScheduledPassiveDiscovery() {
		if (!properties.isEnabled()) {
			log.info("Scheduled SP2KP discovery skipped: crawler is disabled.");
			return;
		}

		log.info("Running scheduled passive SP2KP frontend asset discovery...");
		try {
			StartRunRequest request = StartRunRequest.builder()
					.runCandidateGeneration(properties.isCandidateGenerationEnabled())
					.notes("Scheduled passive crawl execution")
					.build();
			catalogService.executeDiscoveryRun(request);
		} catch (Exception e) {
			log.error("Scheduled SP2KP discovery run failed: {}", e.getMessage(), e);
		}
	}
}
