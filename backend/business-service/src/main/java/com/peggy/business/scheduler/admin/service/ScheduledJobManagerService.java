package com.peggy.business.scheduler.admin.service;

import com.peggy.business.scheduler.admin.dto.ScheduledJobExecutionLogDTO;
import com.peggy.business.scheduler.admin.dto.ScheduledJobSummaryDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobRequestDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobResultDTO;

import java.util.List;

/**
 * Service orchestrating scheduled job registrations, status monitoring,
 * execution history aggregation, and safe administrative manual triggering.
 */
public interface ScheduledJobManagerService {

	/**
	 * List all registered Spring Boot schedulers with real-time status and calculated next execution timestamps.
	 */
	List<ScheduledJobSummaryDTO> listJobs();

	/**
	 * Retrieve a single scheduler's configuration and telemetry.
	 */
	ScheduledJobSummaryDTO getJob(String jobId);

	/**
	 * Manually trigger execution of a registered scheduler with optional runtime parameters.
	 */
	TriggerJobResultDTO triggerJob(String jobId, TriggerJobRequestDTO request);

	/**
	 * Enable or disable a registered scheduler from firing automatically.
	 */
	ScheduledJobSummaryDTO toggleJob(String jobId, Boolean enabled);

	/**
	 * Retrieve execution history logs filtered by job ID, status, and result limit.
	 */
	List<ScheduledJobExecutionLogDTO> listExecutionHistory(String jobId, String status, int limit);

	/**
	 * Clear execution history logs for a specific job or all jobs.
	 */
	void clearExecutionHistory(String jobId);
}
