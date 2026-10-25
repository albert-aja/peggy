package com.peggy.business.infrastructure.telemetry.sla.dto;

import com.peggy.business.infrastructure.telemetry.sla.SlaProbeStatus;
import com.peggy.business.infrastructure.telemetry.sla.SlaTarget;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

/**
 * Aggregated SLA metrics and percentile statistics for an individual probe target.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SlaTargetMetricsDTO implements Serializable {
	private SlaTarget target;
	private String displayName;
	private String endpoint;
	private String description;
	private SlaProbeStatus currentStatus;
	private String lastProbeTime;

	// Availability & Counters
	private double uptimePercentage;
	private long totalProbes;
	private long successfulProbes;
	private long degradedProbes;
	private long failedProbes;

	// Latency percentiles & descriptive stats (in milliseconds)
	private double p50Ms;
	private double p95Ms;
	private double p99Ms;
	private double minLatencyMs;
	private double maxLatencyMs;
	private double avgLatencyMs;
	private double lastLatencyMs;

	// SLA Compliance Indicators
	private boolean slaBreached;
	private double targetUptimePct;
	private double p95ThresholdMs;
	private double p99ThresholdMs;

	// Recent sample stream for sparkline charts
	private List<ProbeSampleDTO> recentSamples;
}
