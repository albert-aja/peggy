package com.peggy.business.infrastructure.telemetry.sla.dto;

import com.peggy.business.infrastructure.telemetry.sla.SlaProbeStatus;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

/**
 * System-wide synthetic SLA telemetry overview covering all infrastructure components.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SlaSystemOverviewDTO implements Serializable {
	private SlaProbeStatus overallStatus;
	private double overallUptimePercentage;
	private double overallP50Ms;
	private double overallP95Ms;
	private double overallP99Ms;
	private long totalProbesConducted;
	private String lastCycleTimestamp;
	private int cycleIntervalSeconds;
	private boolean daemonEnabled;
	private int activeIncidentCount;
	private boolean overallSlaBreached;

	private List<SlaTargetMetricsDTO> targets;
}
