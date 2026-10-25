package com.peggy.business.infrastructure.telemetry.sla.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Runtime configuration for synthetic SLA probes and SLO thresholds.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SlaConfigDTO implements Serializable {
	@Builder.Default
	private int probeIntervalSeconds = 60;

	@Builder.Default
	private int timeoutMs = 3000;

	@Builder.Default
	private double targetUptimePercentage = 99.9;

	@Builder.Default
	private double warningP95ThresholdMs = 150.0;

	@Builder.Default
	private double criticalP99ThresholdMs = 350.0;

	@Builder.Default
	private boolean daemonEnabled = true;

	private String alertWebhookUrl;

	@Builder.Default
	private int maxHistoryPerTarget = 500;
}
