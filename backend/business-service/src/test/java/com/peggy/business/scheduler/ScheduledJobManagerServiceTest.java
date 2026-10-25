package com.peggy.business.scheduler;

import com.peggy.business.email.scheduler.MonthlyDigestScheduler;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import com.peggy.business.recurring.scheduler.RecurringExecutionScheduler;
import com.peggy.business.scheduler.admin.dto.ScheduledJobExecutionLogDTO;
import com.peggy.business.scheduler.admin.dto.ScheduledJobSummaryDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobRequestDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobResultDTO;
import com.peggy.business.scheduler.admin.service.impl.ScheduledJobManagerServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ScheduledJobManagerServiceTest {

	@Mock
	private RecurringExecutionScheduler recurringExecutionScheduler;

	@Mock
	private MarketFeedService marketFeedService;

	@Mock
	private BalanceSnapshotService balanceSnapshotService;

	@Mock
	private MonthlyDigestScheduler monthlyDigestScheduler;

	@Mock
	private ExecutionLogMapper executionLogMapper;

	@InjectMocks
	private ScheduledJobManagerServiceImpl schedulerService;

	@BeforeEach
	void setUp() {
		schedulerService.init();
	}

	@Test
	@DisplayName("listJobs returns registered Spring Boot cron jobs with next execution timestamp")
	void testListJobs() {
		List<ScheduledJobSummaryDTO> jobs = schedulerService.listJobs();

		assertThat(jobs).isNotEmpty();
		assertThat(jobs).hasSize(4);
		assertThat(jobs).extracting(ScheduledJobSummaryDTO::getJobId)
				.containsExactlyInAnyOrder(
						"RECURRING_EXECUTION",
						"MARKET_FEED_PULL",
						"DAILY_BALANCE_SNAPSHOT",
						"MONTHLY_EMAIL_DIGEST"
				);

		ScheduledJobSummaryDTO recurring = jobs.stream()
				.filter(j -> j.getJobId().equals("RECURRING_EXECUTION"))
				.findFirst()
				.orElseThrow();

		assertThat(recurring.getName()).contains("Recurring");
		assertThat(recurring.isEnabled()).isTrue();
		assertThat(recurring.getNextRunTime()).isNotNull();
	}

	@Test
	@DisplayName("getJob returns correct single job summary")
	void testGetJob() {
		ScheduledJobSummaryDTO job = schedulerService.getJob("MARKET_FEED_PULL");

		assertThat(job).isNotNull();
		assertThat(job.getJobId()).isEqualTo("MARKET_FEED_PULL");
		assertThat(job.getGroup()).isEqualTo("Market Feeds");
		assertThat(job.getCronExpression()).isNotBlank();
	}

	@Test
	@DisplayName("getJob throws on unknown job ID")
	void testGetJobUnknown() {
		assertThatThrownBy(() -> schedulerService.getJob("NON_EXISTENT_JOB"))
				.isInstanceOf(IllegalArgumentException.class)
				.hasMessageContaining("Unknown scheduled job ID");
	}

	@Test
	@DisplayName("triggerJob executes Recurring Execution scheduler")
	void testTriggerRecurringJob() {
		when(recurringExecutionScheduler.processDueItems()).thenReturn(5);

		TriggerJobResultDTO result = schedulerService.triggerJob("RECURRING_EXECUTION", null);

		assertThat(result.getStatus()).isEqualTo("SUCCESS");
		assertThat(result.getItemsProcessed()).isEqualTo(5);
		assertThat(result.getMessage()).contains("Processed 5 due recurring rules");
		assertThat(result.getDurationMs()).isNotNull();
		verify(recurringExecutionScheduler, times(1)).processDueItems();

		// Check telemetry updated
		ScheduledJobSummaryDTO job = schedulerService.getJob("RECURRING_EXECUTION");
		assertThat(job.getTotalRuns()).isEqualTo(1L);
		assertThat(job.getSuccessRuns()).isEqualTo(1L);
	}

	@Test
	@DisplayName("triggerJob executes Market Feed sync")
	void testTriggerMarketFeedJob() {
		MarketFeedSyncResultDTO syncDto = MarketFeedSyncResultDTO.builder()
				.status("SUCCESS")
				.message("Synced 8 currencies")
				.currenciesUpdated(8)
				.durationMs(142L)
				.build();
		when(marketFeedService.syncAllMarketFeeds()).thenReturn(syncDto);

		TriggerJobResultDTO result = schedulerService.triggerJob("MARKET_FEED_PULL", TriggerJobRequestDTO.builder().force(true).build());

		assertThat(result.getStatus()).isEqualTo("SUCCESS");
		assertThat(result.getItemsProcessed()).isEqualTo(8);
		verify(marketFeedService, times(1)).syncAllMarketFeeds();
	}

	@Test
	@DisplayName("triggerJob executes Daily Balance Snapshot with custom target date")
	void testTriggerDailyBalanceSnapshotWithDate() {
		TriggerJobRequestDTO req = TriggerJobRequestDTO.builder()
				.targetDate("2026-10-20")
				.build();

		TriggerJobResultDTO result = schedulerService.triggerJob("DAILY_BALANCE_SNAPSHOT", req);

		assertThat(result.getStatus()).isEqualTo("SUCCESS");
		verify(balanceSnapshotService, times(1)).generateDailySnapshotsForDate(LocalDate.of(2026, 10, 20));
	}

	@Test
	@DisplayName("triggerJob executes Monthly Email Digest with force bypass")
	void testTriggerMonthlyEmailDigest() {
		TriggerJobRequestDTO req = TriggerJobRequestDTO.builder()
				.targetMonth("2026-09")
				.force(true)
				.build();
		when(monthlyDigestScheduler.triggerBatchDigest(eq(YearMonth.of(2026, 9)), eq(true))).thenReturn(15);

		TriggerJobResultDTO result = schedulerService.triggerJob("MONTHLY_EMAIL_DIGEST", req);

		assertThat(result.getStatus()).isEqualTo("SUCCESS");
		assertThat(result.getItemsProcessed()).isEqualTo(15);
		verify(monthlyDigestScheduler, times(1)).triggerBatchDigest(YearMonth.of(2026, 9), true);
	}

	@Test
	@DisplayName("toggleJob toggles enable status")
	void testToggleJob() {
		ScheduledJobSummaryDTO toggled = schedulerService.toggleJob("DAILY_BALANCE_SNAPSHOT", false);
		assertThat(toggled.isEnabled()).isFalse();
		assertThat(toggled.getStatus()).isEqualTo("PAUSED");

		ScheduledJobSummaryDTO toggledBack = schedulerService.toggleJob("DAILY_BALANCE_SNAPSHOT", true);
		assertThat(toggledBack.isEnabled()).isTrue();
		assertThat(toggledBack.getStatus()).isEqualTo("IDLE");
	}

	@Test
	@DisplayName("listExecutionHistory records and filters manual triggers")
	void testExecutionHistory() {
		when(recurringExecutionScheduler.processDueItems()).thenReturn(2);
		schedulerService.triggerJob("RECURRING_EXECUTION", null);

		List<ScheduledJobExecutionLogDTO> history = schedulerService.listExecutionHistory("RECURRING_EXECUTION", "SUCCESS", 10);
		assertThat(history).isNotEmpty();
		assertThat(history.get(0).getJobId()).isEqualTo("RECURRING_EXECUTION");
		assertThat(history.get(0).getTriggeredBy()).isEqualTo("ADMIN_MANUAL");

		schedulerService.clearExecutionHistory("RECURRING_EXECUTION");
		List<ScheduledJobExecutionLogDTO> cleared = schedulerService.listExecutionHistory("RECURRING_EXECUTION", "ALL", 10);
		assertThat(cleared).isEmpty();
	}
}
