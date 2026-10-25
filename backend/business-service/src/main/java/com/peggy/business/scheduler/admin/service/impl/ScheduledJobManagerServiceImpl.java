package com.peggy.business.scheduler.admin.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.email.scheduler.MonthlyDigestScheduler;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import com.peggy.business.recurring.scheduler.RecurringExecutionScheduler;
import com.peggy.business.scheduler.admin.dto.ScheduledJobExecutionLogDTO;
import com.peggy.business.scheduler.admin.dto.ScheduledJobSummaryDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobRequestDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobResultDTO;
import com.peggy.business.scheduler.admin.service.ScheduledJobManagerService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.support.CronExpression;
import org.springframework.stereotype.Service;

import jakarta.annotation.PostConstruct;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Enterprise service implementation managing Spring Boot cron schedulers,
 * providing live health telemetry, manual trigger buttons, and execution audit history.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ScheduledJobManagerServiceImpl implements ScheduledJobManagerService {

	private final RecurringExecutionScheduler recurringExecutionScheduler;
	private final MarketFeedService marketFeedService;
	private final BalanceSnapshotService balanceSnapshotService;
	private final MonthlyDigestScheduler monthlyDigestScheduler;

	@Autowired(required = false)
	private ExecutionLogMapper executionLogMapper;

	@Value("${peggy.scheduler.recurring.cron:0 * * * * ?}")
	private String recurringCron;

	@Value("${peggy.scheduler.market-feeds.cron:0 0 */4 * * ?}")
	private String marketFeedCron;

	@Value("${peggy.scheduler.email-digest.cron:0 0 8 1 * ?}")
	private String emailDigestCron;

	private static final String DAILY_SNAPSHOT_CRON = "0 0 1 * * ?";
	private static final int MAX_HISTORY_ITEMS = 250;

	// In-memory runtime job descriptor cache
	private final Map<String, JobDescriptor> jobDescriptors = new ConcurrentHashMap<>();
	// In-memory execution history log ring-buffer
	private final List<ScheduledJobExecutionLogDTO> inMemoryHistory = new CopyOnWriteArrayList<>();

	@PostConstruct
	public void init() {
		registerJob(JobDescriptor.builder()
				.jobId("RECURRING_EXECUTION")
				.name("Recurring Transactions & Interest Accrual")
				.group("Financial Automation")
				.description("Processes due recurring transactions and monthly interest accrual sources.")
				.cronExpression(recurringCron)
				.humanSchedule("Every minute (0 * * * * ?)")
				.enabled(true)
				.status("IDLE")
				.supportedParameters(List.of("targetId (Rule ID)"))
				.build());

		registerJob(JobDescriptor.builder()
				.jobId("MARKET_FEED_PULL")
				.name("Market FX Exchange Rates Feed Puller")
				.group("Market Feeds")
				.description("Pulls live FX market exchange rates from external financial APIs and updates Redis cache.")
				.cronExpression(marketFeedCron)
				.humanSchedule("Every 4 hours (0 0 */4 * * ?)")
				.enabled(true)
				.status("IDLE")
				.supportedParameters(List.of("force (bypass cache)"))
				.build());

		registerJob(JobDescriptor.builder()
				.jobId("DAILY_BALANCE_SNAPSHOT")
				.name("Daily Pocket Balance Snapshot Engine")
				.group("Snapshot & Analytics")
				.description("Calculates end-of-day balance snapshots for all active user pockets for historical analytics.")
				.cronExpression(DAILY_SNAPSHOT_CRON)
				.humanSchedule("Daily at 01:00 AM (0 0 1 * * ?)")
				.enabled(true)
				.status("IDLE")
				.supportedParameters(List.of("targetDate (YYYY-MM-DD)"))
				.build());

		registerJob(JobDescriptor.builder()
				.jobId("MONTHLY_EMAIL_DIGEST")
				.name("Monthly Financial Insights Digest Dispatcher")
				.group("Digest & Notifications")
				.description("Aggregates monthly savings rates, top categories, and dispatches HTML report card digests.")
				.cronExpression(emailDigestCron)
				.humanSchedule("Monthly on 1st at 08:00 AM (0 0 8 1 * ?)")
				.enabled(true)
				.status("IDLE")
				.supportedParameters(List.of("targetMonth (YYYY-MM)", "force (bypass lock)"))
				.build());

		log.info("Initialized ScheduledJobManagerService with {} registered schedulers.", jobDescriptors.size());
	}

	private void registerJob(JobDescriptor descriptor) {
		jobDescriptors.put(descriptor.getJobId(), descriptor);
	}

	@Override
	public List<ScheduledJobSummaryDTO> listJobs() {
		List<ScheduledJobSummaryDTO> summaries = new ArrayList<>();
		for (JobDescriptor desc : jobDescriptors.values()) {
			summaries.add(toSummaryDTO(desc));
		}
		// Sort by group then name
		summaries.sort(Comparator.comparing(ScheduledJobSummaryDTO::getGroup)
				.thenComparing(ScheduledJobSummaryDTO::getName));
		return summaries;
	}

	@Override
	public ScheduledJobSummaryDTO getJob(String jobId) {
		JobDescriptor desc = jobDescriptors.get(jobId);
		if (desc == null) {
			throw new IllegalArgumentException("Unknown scheduled job ID: " + jobId);
		}
		return toSummaryDTO(desc);
	}

	@Override
	public TriggerJobResultDTO triggerJob(String jobId, TriggerJobRequestDTO request) {
		JobDescriptor desc = jobDescriptors.get(jobId);
		if (desc == null) {
			throw new IllegalArgumentException("Unknown scheduled job ID: " + jobId);
		}

		if (request == null) {
			request = TriggerJobRequestDTO.builder().build();
		}

		log.info("Admin manually triggering scheduled job: {} with parameters: {}", jobId, request);
		long startTime = System.currentTimeMillis();
		LocalDateTime startDateTime = LocalDateTime.now();
		desc.setStatus("RUNNING");

		String execLogId = UUID.randomUUID().toString();
		int itemsProcessed = 0;
		String status = "SUCCESS";
		String message = "Job executed successfully";
		Map<String, Object> details = new HashMap<>();

		try {
			switch (jobId) {
				case "RECURRING_EXECUTION":
					if (request.getTargetId() != null) {
						boolean executed = recurringExecutionScheduler.executeSingleRule(request.getTargetId());
						itemsProcessed = executed ? 1 : 0;
						message = executed ? "Single recurring rule ID " + request.getTargetId() + " executed"
								: "Recurring rule ID " + request.getTargetId() + " not found or skipped";
						details.put("ruleId", request.getTargetId());
						details.put("ruleExecuted", executed);
					} else {
						itemsProcessed = recurringExecutionScheduler.processDueItems();
						message = "Processed " + itemsProcessed + " due recurring rules / interest sources";
						details.put("itemsProcessed", itemsProcessed);
					}
					break;

				case "MARKET_FEED_PULL":
					MarketFeedSyncResultDTO syncResult = marketFeedService.syncAllMarketFeeds();
					itemsProcessed = syncResult.getCurrenciesUpdated();
					message = "Market feed sync: " + syncResult.getStatus() + " (" + syncResult.getMessage() + ")";
					details.put("currenciesUpdated", syncResult.getCurrenciesUpdated());
					details.put("syncStatus", syncResult.getStatus());
					details.put("feedDurationMs", syncResult.getDurationMs());
					if ("FAILED".equalsIgnoreCase(syncResult.getStatus())) {
						status = "FAILED";
					}
					break;

				case "DAILY_BALANCE_SNAPSHOT":
					LocalDate targetDate = LocalDate.now().minusDays(1);
					if (request.getTargetDate() != null && !request.getTargetDate().isBlank()) {
						targetDate = LocalDate.parse(request.getTargetDate(), DateTimeFormatter.ISO_LOCAL_DATE);
					}
					balanceSnapshotService.generateDailySnapshotsForDate(targetDate);
					itemsProcessed = 1; // Snapshot batch executed
					message = "Generated daily balance snapshots for date: " + targetDate;
					details.put("snapshotDate", targetDate.toString());
					break;

				case "MONTHLY_EMAIL_DIGEST":
					YearMonth targetMonth = YearMonth.now().minusMonths(1);
					if (request.getTargetMonth() != null && !request.getTargetMonth().isBlank()) {
						targetMonth = YearMonth.parse(request.getTargetMonth());
					}
					boolean force = Boolean.TRUE.equals(request.getForce());
					itemsProcessed = monthlyDigestScheduler.triggerBatchDigest(targetMonth, force);
					message = "Dispatched " + itemsProcessed + " monthly email digests for period " + targetMonth;
					details.put("targetMonth", targetMonth.toString());
					details.put("forcedBypass", force);
					break;

				default:
					throw new UnsupportedOperationException("Unsupported job ID: " + jobId);
			}
		} catch (Exception e) {
			log.error("Error executing manual trigger for job: {}", jobId, e);
			status = "FAILED";
			message = "Execution failed: " + (e.getMessage() != null ? e.getMessage() : e.getClass().getSimpleName());
			details.put("error", e.getMessage());
		} finally {
			long durationMs = System.currentTimeMillis() - startTime;
			LocalDateTime endDateTime = LocalDateTime.now();
			desc.setStatus("IDLE");

			// Update runtime stats
			desc.setLastRunTime(startDateTime);
			desc.setLastDurationMs(durationMs);
			desc.setLastStatus(status);
			desc.setLastSummary(message);
			desc.getTotalRuns().incrementAndGet();
			if ("SUCCESS".equals(status)) {
				desc.getSuccessRuns().incrementAndGet();
			} else {
				desc.getFailedRuns().incrementAndGet();
			}
			desc.getTotalDurationMs().addAndGet(durationMs);

			// Record history entry
			ScheduledJobExecutionLogDTO logEntry = ScheduledJobExecutionLogDTO.builder()
					.id(execLogId)
					.jobId(jobId)
					.jobName(desc.getName())
					.triggeredBy("ADMIN_MANUAL")
					.startTime(startDateTime)
					.endTime(endDateTime)
					.durationMs(durationMs)
					.status(status)
					.itemsProcessed(itemsProcessed)
					.summary(message)
					.metadata(details)
					.errorMessage("FAILED".equals(status) ? message : null)
					.build();

			recordExecution(logEntry);

			// Persist to database execution_logs if mapper available
			persistExecutionLog(logEntry, jobId, itemsProcessed);

			return TriggerJobResultDTO.builder()
					.jobId(jobId)
					.status(status)
					.durationMs(durationMs)
					.itemsProcessed(itemsProcessed)
					.message(message)
					.executionLogId(execLogId)
					.executedAt(startDateTime)
					.details(details)
					.build();
		}
	}

	@Override
	public ScheduledJobSummaryDTO toggleJob(String jobId, Boolean enabled) {
		JobDescriptor desc = jobDescriptors.get(jobId);
		if (desc == null) {
			throw new IllegalArgumentException("Unknown scheduled job ID: " + jobId);
		}
		boolean nextState = enabled != null ? enabled : !desc.isEnabled();
		desc.setEnabled(nextState);
		desc.setStatus(nextState ? "IDLE" : "PAUSED");
		log.info("Scheduled job '{}' enabled status toggled to: {}", jobId, nextState);
		return toSummaryDTO(desc);
	}

	@Override
	public List<ScheduledJobExecutionLogDTO> listExecutionHistory(String jobId, String status, int limit) {
		List<ScheduledJobExecutionLogDTO> result = new ArrayList<>();

		// 1. Gather in-memory history logs
		for (ScheduledJobExecutionLogDTO entry : inMemoryHistory) {
			if (jobId != null && !jobId.isBlank() && !jobId.equalsIgnoreCase(entry.getJobId())) {
				continue;
			}
			if (status != null && !status.isBlank() && !"ALL".equalsIgnoreCase(status)
					&& !status.equalsIgnoreCase(entry.getStatus())) {
				continue;
			}
			result.add(entry);
		}

		// 2. Supplement from database execution_logs if available and limit not yet met
		if (executionLogMapper != null && result.size() < limit) {
			try {
				LambdaQueryWrapper<ExecutionLog> query = new LambdaQueryWrapper<>();
				query.orderByDesc(ExecutionLog::getExecutedAt).last("LIMIT " + limit);
				List<ExecutionLog> dbLogs = executionLogMapper.selectList(query);
				if (dbLogs != null) {
					for (ExecutionLog dbLog : dbLogs) {
						String mappedJobId = mapExecutionTypeToJobId(dbLog.getExecutionType());
						if (jobId != null && !jobId.isBlank() && !jobId.equalsIgnoreCase(mappedJobId)) {
							continue;
						}
						String mappedStatus = "completed".equalsIgnoreCase(dbLog.getStatus()) ? "SUCCESS"
								: dbLog.getStatus() != null ? dbLog.getStatus().toUpperCase() : "SUCCESS";
						if (status != null && !status.isBlank() && !"ALL".equalsIgnoreCase(status)
								&& !status.equalsIgnoreCase(mappedStatus)) {
							continue;
						}

						// Check if already in result by key or ID
						boolean alreadyPresent = result.stream().anyMatch(e ->
								e.getId().equals(String.valueOf(dbLog.getId()))
										|| (e.getSummary() != null && e.getSummary().contains(String.valueOf(dbLog.getExecutionKey()))));

						if (!alreadyPresent) {
							result.add(ScheduledJobExecutionLogDTO.builder()
									.id("db-" + dbLog.getId())
									.jobId(mappedJobId)
									.jobName(getJobNameForId(mappedJobId))
									.triggeredBy("CRON")
									.startTime(dbLog.getExecutedAt() != null ? dbLog.getExecutedAt() : dbLog.getCreateTime())
									.endTime(dbLog.getExecutedAt())
									.durationMs(null)
									.status(mappedStatus)
									.itemsProcessed(1)
									.summary("Cron run " + dbLog.getExecutionType() + " [Key: " + dbLog.getExecutionKey() + "]")
									.errorMessage(null)
									.build());
						}
					}
				}
			} catch (Exception e) {
				log.warn("Could not query database execution_logs table: {}", e.getMessage());
			}
		}

		// Sort desc by start time
		result.sort((a, b) -> {
			if (a.getStartTime() == null || b.getStartTime() == null) return 0;
			return b.getStartTime().compareTo(a.getStartTime());
		});

		if (result.size() > limit) {
			return result.subList(0, limit);
		}
		return result;
	}

	@Override
	public void clearExecutionHistory(String jobId) {
		if (jobId == null || jobId.isBlank() || "ALL".equalsIgnoreCase(jobId)) {
			inMemoryHistory.clear();
			log.info("Cleared all in-memory scheduled job execution history.");
		} else {
			inMemoryHistory.removeIf(e -> jobId.equalsIgnoreCase(e.getJobId()));
			log.info("Cleared in-memory execution history for job ID: {}", jobId);
		}
	}

	private void recordExecution(ScheduledJobExecutionLogDTO entry) {
		inMemoryHistory.add(0, entry);
		while (inMemoryHistory.size() > MAX_HISTORY_ITEMS) {
			inMemoryHistory.remove(inMemoryHistory.size() - 1);
		}
	}

	private void persistExecutionLog(ScheduledJobExecutionLogDTO entry, String jobId, int itemsProcessed) {
		if (executionLogMapper == null) {
			return;
		}
		try {
			ExecutionLog dbLog = new ExecutionLog();
			dbLog.setUserId(0L); // System administrator
			dbLog.setExecutionType(mapJobIdToExecutionType(jobId));
			dbLog.setReferenceId(0L);
			dbLog.setExecutionKey("manual-" + jobId.toLowerCase() + "-" + System.currentTimeMillis());
			dbLog.setStatus("SUCCESS".equalsIgnoreCase(entry.getStatus()) ? "completed" : "failed");
			dbLog.setMetadata("{\"durationMs\":" + entry.getDurationMs() + ",\"items\":" + itemsProcessed + ",\"trigger\":\"ADMIN_MANUAL\"}");
			dbLog.setExecutedAt(entry.getStartTime());
			executionLogMapper.insert(dbLog);
		} catch (Exception e) {
			log.warn("Could not persist manual execution log to DB: {}", e.getMessage());
		}
	}

	private ScheduledJobSummaryDTO toSummaryDTO(JobDescriptor desc) {
		LocalDateTime nextRun = null;
		if (desc.isEnabled() && desc.getCronExpression() != null && !desc.getCronExpression().isBlank()) {
			try {
				CronExpression cron = CronExpression.parse(desc.getCronExpression());
				nextRun = cron.next(LocalDateTime.now());
			} catch (Exception e) {
				log.debug("Unable to parse cron expression '{}': {}", desc.getCronExpression(), e.getMessage());
			}
		}

		long total = desc.getTotalRuns().get();
		double avgDuration = total > 0 ? (double) desc.getTotalDurationMs().get() / total : 0.0;

		return ScheduledJobSummaryDTO.builder()
				.jobId(desc.getJobId())
				.name(desc.getName())
				.group(desc.getGroup())
				.description(desc.getDescription())
				.cronExpression(desc.getCronExpression())
				.humanSchedule(desc.getHumanSchedule())
				.enabled(desc.isEnabled())
				.status(desc.getStatus())
				.lastRunTime(desc.getLastRunTime())
				.lastDurationMs(desc.getLastDurationMs())
				.lastStatus(desc.getLastStatus())
				.lastSummary(desc.getLastSummary())
				.nextRunTime(nextRun)
				.totalRuns(total)
				.successRuns(desc.getSuccessRuns().get())
				.failedRuns(desc.getFailedRuns().get())
				.averageDurationMs(Math.round(avgDuration * 100.0) / 100.0)
				.supportedParameters(desc.getSupportedParameters())
				.build();
	}

	private String mapJobIdToExecutionType(String jobId) {
		return switch (jobId) {
			case "RECURRING_EXECUTION" -> "recurring";
			case "MARKET_FEED_PULL" -> "market_feed";
			case "DAILY_BALANCE_SNAPSHOT" -> "snapshot";
			case "MONTHLY_EMAIL_DIGEST" -> "monthly_digest";
			default -> "system_job";
		};
	}

	private String mapExecutionTypeToJobId(String executionType) {
		if (executionType == null) return "RECURRING_EXECUTION";
		return switch (executionType.toLowerCase()) {
			case "recurring", "interest" -> "RECURRING_EXECUTION";
			case "market_feed" -> "MARKET_FEED_PULL";
			case "snapshot" -> "DAILY_BALANCE_SNAPSHOT";
			case "monthly_digest", "email_digest" -> "MONTHLY_EMAIL_DIGEST";
			default -> "RECURRING_EXECUTION";
		};
	}

	private String getJobNameForId(String jobId) {
		JobDescriptor desc = jobDescriptors.get(jobId);
		return desc != null ? desc.getName() : jobId;
	}

	@lombok.Data
	@lombok.Builder
	private static class JobDescriptor {
		private String jobId;
		private String name;
		private String group;
		private String description;
		private String cronExpression;
		private String humanSchedule;
		private boolean enabled;
		private String status;
		private LocalDateTime lastRunTime;
		private Long lastDurationMs;
		private String lastStatus;
		private String lastSummary;
		@lombok.Builder.Default
		private AtomicLong totalRuns = new AtomicLong(0);
		@lombok.Builder.Default
		private AtomicLong successRuns = new AtomicLong(0);
		@lombok.Builder.Default
		private AtomicLong failedRuns = new AtomicLong(0);
		@lombok.Builder.Default
		private AtomicLong totalDurationMs = new AtomicLong(0);
		private List<String> supportedParameters;
	}
}
