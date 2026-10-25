package com.peggy.business.scheduler.admin.controller;

import com.peggy.business.scheduler.admin.dto.ScheduledJobExecutionLogDTO;
import com.peggy.business.scheduler.admin.dto.ScheduledJobSummaryDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobRequestDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobResultDTO;
import com.peggy.business.scheduler.admin.service.ScheduledJobManagerService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Administrative controller for Scheduled Jobs Trigger Console.
 * Provides live telemetry, execution history, duration metrics,
 * and safe manual trigger endpoints for all Spring Boot cron schedulers.
 */
@Slf4j
@RestController
@RequestMapping({"/api/v1/admin/scheduler", "/api/admin/scheduler"})
@RequiredArgsConstructor
public class AdminSchedulerController {

	private final ScheduledJobManagerService schedulerService;

	/**
	 * List all registered Spring Boot schedulers with real-time status and telemetry.
	 */
	@GetMapping("/jobs")
	public BaseResponse<List<ScheduledJobSummaryDTO>> listJobs() {
		return BaseResponse.ok(schedulerService.listJobs());
	}

	/**
	 * Retrieve a single scheduler's configuration and telemetry.
	 */
	@GetMapping("/jobs/{jobId}")
	public BaseResponse<ScheduledJobSummaryDTO> getJob(@PathVariable String jobId) {
		return BaseResponse.ok(schedulerService.getJob(jobId));
	}

	/**
	 * Manually trigger execution of a registered scheduler.
	 */
	@PostMapping("/jobs/{jobId}/trigger")
	public BaseResponse<TriggerJobResultDTO> triggerJob(
			@PathVariable String jobId,
			@RequestBody(required = false) TriggerJobRequestDTO request) {
		TriggerJobResultDTO result = schedulerService.triggerJob(jobId, request);
		return BaseResponse.ok(result);
	}

	/**
	 * Enable or disable a registered scheduler from firing automatically.
	 */
	@PostMapping("/jobs/{jobId}/toggle")
	public BaseResponse<ScheduledJobSummaryDTO> toggleJob(
			@PathVariable String jobId,
			@RequestParam(required = false) Boolean enabled) {
		return BaseResponse.ok(schedulerService.toggleJob(jobId, enabled));
	}

	/**
	 * Retrieve execution history logs filtered by job ID, status, and result limit.
	 */
	@GetMapping("/history")
	public BaseResponse<List<ScheduledJobExecutionLogDTO>> getExecutionHistory(
			@RequestParam(required = false) String jobId,
			@RequestParam(required = false) String status,
			@RequestParam(defaultValue = "50") int limit) {
		return BaseResponse.ok(schedulerService.listExecutionHistory(jobId, status, limit));
	}

	/**
	 * Clear execution history logs.
	 */
	@DeleteMapping("/history")
	public BaseResponse<String> clearExecutionHistory(
			@RequestParam(required = false) String jobId) {
		schedulerService.clearExecutionHistory(jobId);
		return BaseResponse.ok("Execution history cleared successfully");
	}
}
