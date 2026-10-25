package com.peggy.business.infrastructure.telemetry.sla.service;

import com.peggy.business.infrastructure.telemetry.sla.SlaProbeStatus;
import com.peggy.business.infrastructure.telemetry.sla.SlaTarget;
import com.peggy.business.infrastructure.telemetry.sla.dto.ProbeSampleDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaConfigDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaSystemOverviewDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaTargetMetricsDTO;

import java.util.List;

/**
 * Service orchestrating synthetic end-to-end SLA health probes,
 * computing real-time latency percentiles (p50, p95, p99),
 * and tracking system-wide SLA availability against SLO targets.
 */
public interface SlaProbeService {

	/**
	 * Retrieve comprehensive SLA telemetry overview across all infrastructure targets.
	 */
	SlaSystemOverviewDTO getSystemOverview();

	/**
	 * Retrieve detailed SLA metrics and percentile distributions for all registered targets.
	 */
	List<SlaTargetMetricsDTO> getTargetMetrics();

	/**
	 * Retrieve SLA metrics and percentile distributions for a single target.
	 */
	SlaTargetMetricsDTO getTargetMetrics(SlaTarget target);

	/**
	 * Manually trigger an immediate synthetic probe cycle across all infrastructure targets.
	 */
	SlaSystemOverviewDTO triggerSyntheticProbeCycle();

	/**
	 * List historical probe execution samples filtered by target and status.
	 */
	List<ProbeSampleDTO> listHistory(SlaTarget target, SlaProbeStatus status, int limit);

	/**
	 * Reset in-memory telemetry buffers and counters.
	 */
	void resetTelemetry();

	/**
	 * Retrieve current runtime configuration and SLO thresholds.
	 */
	SlaConfigDTO getConfig();

	/**
	 * Update runtime configuration and SLO thresholds.
	 */
	SlaConfigDTO updateConfig(SlaConfigDTO config);
}
