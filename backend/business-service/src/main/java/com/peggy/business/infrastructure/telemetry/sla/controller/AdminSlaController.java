package com.peggy.business.infrastructure.telemetry.sla.controller;

import com.peggy.business.infrastructure.telemetry.sla.SlaProbeStatus;
import com.peggy.business.infrastructure.telemetry.sla.SlaTarget;
import com.peggy.business.infrastructure.telemetry.sla.dto.ProbeSampleDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaConfigDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaSystemOverviewDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaTargetMetricsDTO;
import com.peggy.business.infrastructure.telemetry.sla.service.SlaProbeService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Administrative controller for Synthetic SLA Health Probes & Latency Percentiles Console.
 * Exposes live health status, p50/p95/p99 percentiles, and manual probe triggers.
 */
@Slf4j
@RestController
@RequestMapping({"/api/v1/admin/sla", "/api/admin/sla"})
@RequiredArgsConstructor
public class AdminSlaController {

	private final SlaProbeService slaProbeService;

	/**
	 * Retrieve overall system SLA overview, uptime %, and target summaries.
	 */
	@GetMapping("/overview")
	public BaseResponse<SlaSystemOverviewDTO> getOverview() {
		return BaseResponse.ok(slaProbeService.getSystemOverview());
	}

	/**
	 * Retrieve detailed metrics and percentiles for all registered infrastructure targets.
	 */
	@GetMapping("/targets")
	public BaseResponse<List<SlaTargetMetricsDTO>> getTargets() {
		return BaseResponse.ok(slaProbeService.getTargetMetrics());
	}

	/**
	 * Retrieve detailed metrics and percentiles for a specific target.
	 */
	@GetMapping("/targets/{target}")
	public BaseResponse<SlaTargetMetricsDTO> getTarget(@PathVariable SlaTarget target) {
		return BaseResponse.ok(slaProbeService.getTargetMetrics(target));
	}

	/**
	 * Manually trigger an immediate end-to-end synthetic probe cycle.
	 */
	@PostMapping("/probe")
	public BaseResponse<SlaSystemOverviewDTO> triggerProbe() {
		log.info("Manual synthetic SLA probe triggered via admin console");
		return BaseResponse.ok(slaProbeService.triggerSyntheticProbeCycle());
	}

	/**
	 * Retrieve historical probe execution log samples.
	 */
	@GetMapping("/history")
	public BaseResponse<List<ProbeSampleDTO>> getHistory(
			@RequestParam(required = false) SlaTarget target,
			@RequestParam(required = false) SlaProbeStatus status,
			@RequestParam(defaultValue = "50") int limit) {
		return BaseResponse.ok(slaProbeService.listHistory(target, status, limit));
	}

	/**
	 * Reset in-memory telemetry buffers and counters.
	 */
	@PostMapping("/reset")
	public BaseResponse<String> resetTelemetry() {
		slaProbeService.resetTelemetry();
		return BaseResponse.ok("Telemetry sample buffers and metrics successfully reset");
	}

	/**
	 * Retrieve current runtime configuration and SLO thresholds.
	 */
	@GetMapping("/config")
	public BaseResponse<SlaConfigDTO> getConfig() {
		return BaseResponse.ok(slaProbeService.getConfig());
	}

	/**
	 * Update runtime configuration and SLO thresholds.
	 */
	@PostMapping("/config")
	public BaseResponse<SlaConfigDTO> updateConfig(@RequestBody SlaConfigDTO config) {
		return BaseResponse.ok(slaProbeService.updateConfig(config));
	}
}
