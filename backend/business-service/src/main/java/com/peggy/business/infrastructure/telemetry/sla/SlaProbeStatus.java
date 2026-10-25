package com.peggy.business.infrastructure.telemetry.sla;

/**
 * Health probe evaluation status.
 */
public enum SlaProbeStatus {
	/**
	 * Probe succeeded and response time is within nominal SLO limits.
	 */
	HEALTHY,

	/**
	 * Probe succeeded but response latency breached warning threshold (e.g. > p95 budget).
	 */
	DEGRADED,

	/**
	 * Probe failed, timed out, or target returned HTTP 5xx / connection error.
	 */
	DOWN
}
