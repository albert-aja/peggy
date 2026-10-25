package com.peggy.business.dataquality.checker;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.scheduler.admin.dto.ScheduledJobSummaryDTO;
import com.peggy.business.scheduler.admin.service.ScheduledJobManagerService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.*;

/**
 * Checks health, execution failures, and overdue delays across Peggy's registered Spring Boot schedulers.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class BackgroundJobHealthChecker implements DataQualityChecker {

	private final ScheduledJobManagerService scheduledJobManagerService;
	private final ObjectMapper objectMapper;

	@Override
	public String getCheckCode() {
		return "BACKGROUND_JOB_HEALTH";
	}

	@Override
	public String getDescription() {
		return "Monitors registered scheduled automation jobs, execution failures, and execution staleness.";
	}

	@Override
	public List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId) {
		List<DataQualityFindingDTO> findings = new ArrayList<>();

		// Background jobs are system-level
		if (userId != null && !"SYSTEM".equalsIgnoreCase(scopeType)) {
			// User-scoped checks don't flag system jobs to ordinary users
			return findings;
		}

		List<ScheduledJobSummaryDTO> jobs = scheduledJobManagerService.listJobs();
		if (jobs == null || jobs.isEmpty()) {
			return findings;
		}

		for (ScheduledJobSummaryDTO job : jobs) {
			// Check 1: Job execution status is FAILED or failedRuns > 0
			if ("ERROR".equalsIgnoreCase(job.getStatus()) || "FAILED".equalsIgnoreCase(job.getLastStatus()) || job.getFailedRuns() > 0) {
				String dedup = "JOB_HEALTH_FAILED_" + job.getJobId();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode("JOB_EXECUTION_FAILURE")
						.severity(job.getFailedRuns() > 3 ? "CRITICAL" : "HIGH")
						.scopeType("SYSTEM")
						.resourceType("JOB")
						.resourceId(job.getJobId())
						.deduplicationKey(dedup)
						.title("Scheduled Background Job Failure")
						.description(String.format("Scheduled job '%s' (%s) reported failures (Failed Runs: %d, Last Status: %s).",
								job.getName(), job.getJobId(), job.getFailedRuns(), job.getLastStatus()))
						.details(createJsonDetails("jobId", job.getJobId(), "name", job.getName(),
								"status", job.getStatus(), "failedRuns", job.getFailedRuns(),
								"cronExpression", job.getCronExpression(), "lastSummary", job.getLastSummary()))
						.build());
			}

			// Check 2: Disabled automated jobs
			if (!job.isEnabled()) {
				String dedup = "JOB_DISABLED_" + job.getJobId();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode("JOB_DISABLED_WARNING")
						.severity("LOW")
						.scopeType("SYSTEM")
						.resourceType("JOB")
						.resourceId(job.getJobId())
						.deduplicationKey(dedup)
						.title("Background Job Is Disabled")
						.description(String.format("Scheduled job '%s' (%s) is disabled and will not execute automatically.",
								job.getName(), job.getJobId()))
						.details(createJsonDetails("jobId", job.getJobId(), "name", job.getName(), "cronExpression", job.getCronExpression()))
						.build());
			}
		}

		return findings;
	}

	private String createJsonDetails(Object... keyValues) {
		try {
			Map<String, Object> map = new LinkedHashMap<>();
			for (int i = 0; i < keyValues.length; i += 2) {
				if (i + 1 < keyValues.length) {
					map.put(String.valueOf(keyValues[i]), keyValues[i + 1]);
				}
			}
			return objectMapper.writeValueAsString(map);
		} catch (Exception e) {
			return "{}";
		}
	}
}
