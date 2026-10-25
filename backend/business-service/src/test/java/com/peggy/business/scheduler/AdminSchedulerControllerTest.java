package com.peggy.business.scheduler;

import com.peggy.business.scheduler.admin.controller.AdminSchedulerController;
import com.peggy.business.scheduler.admin.dto.ScheduledJobExecutionLogDTO;
import com.peggy.business.scheduler.admin.dto.ScheduledJobSummaryDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobRequestDTO;
import com.peggy.business.scheduler.admin.dto.TriggerJobResultDTO;
import com.peggy.business.scheduler.admin.service.ScheduledJobManagerService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminSchedulerControllerTest {

	@Mock
	private ScheduledJobManagerService schedulerService;

	private AdminSchedulerController controller;

	@BeforeEach
	void setUp() {
		controller = new AdminSchedulerController(schedulerService);
	}

	@Test
	@DisplayName("listJobs returns base response with all registered jobs")
	void testListJobs() {
		List<ScheduledJobSummaryDTO> mockJobs = List.of(
				ScheduledJobSummaryDTO.builder()
						.jobId("RECURRING_EXECUTION")
						.name("Recurring Execution")
						.enabled(true)
						.status("IDLE")
						.build()
		);
		when(schedulerService.listJobs()).thenReturn(mockJobs);

		BaseResponse<List<ScheduledJobSummaryDTO>> response = controller.listJobs();

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).hasSize(1);
		assertThat(response.getData().get(0).getJobId()).isEqualTo("RECURRING_EXECUTION");
		verify(schedulerService, times(1)).listJobs();
	}

	@Test
	@DisplayName("getJob returns single job details")
	void testGetJob() {
		ScheduledJobSummaryDTO job = ScheduledJobSummaryDTO.builder()
				.jobId("MARKET_FEED_PULL")
				.name("Market Feed Sync")
				.build();
		when(schedulerService.getJob("MARKET_FEED_PULL")).thenReturn(job);

		BaseResponse<ScheduledJobSummaryDTO> response = controller.getJob("MARKET_FEED_PULL");

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getName()).isEqualTo("Market Feed Sync");
	}

	@Test
	@DisplayName("triggerJob executes manual trigger and returns execution metrics")
	void testTriggerJob() {
		TriggerJobRequestDTO request = TriggerJobRequestDTO.builder().force(true).build();
		TriggerJobResultDTO mockResult = TriggerJobResultDTO.builder()
				.jobId("DAILY_BALANCE_SNAPSHOT")
				.status("SUCCESS")
				.durationMs(45L)
				.itemsProcessed(1)
				.message("Generated snapshots")
				.executedAt(LocalDateTime.now())
				.build();
		when(schedulerService.triggerJob(eq("DAILY_BALANCE_SNAPSHOT"), any())).thenReturn(mockResult);

		BaseResponse<TriggerJobResultDTO> response = controller.triggerJob("DAILY_BALANCE_SNAPSHOT", request);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getStatus()).isEqualTo("SUCCESS");
		assertThat(response.getData().getDurationMs()).isEqualTo(45L);
	}

	@Test
	@DisplayName("toggleJob updates scheduler enabled state")
	void testToggleJob() {
		ScheduledJobSummaryDTO toggled = ScheduledJobSummaryDTO.builder()
				.jobId("DAILY_BALANCE_SNAPSHOT")
				.enabled(false)
				.status("PAUSED")
				.build();
		when(schedulerService.toggleJob("DAILY_BALANCE_SNAPSHOT", false)).thenReturn(toggled);

		BaseResponse<ScheduledJobSummaryDTO> response = controller.toggleJob("DAILY_BALANCE_SNAPSHOT", false);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().isEnabled()).isFalse();
		assertThat(response.getData().getStatus()).isEqualTo("PAUSED");
	}

	@Test
	@DisplayName("getExecutionHistory returns filtered logs")
	void testGetExecutionHistory() {
		List<ScheduledJobExecutionLogDTO> logs = List.of(
				ScheduledJobExecutionLogDTO.builder()
						.id("log-1")
						.jobId("RECURRING_EXECUTION")
						.status("SUCCESS")
						.durationMs(12L)
						.build()
		);
		when(schedulerService.listExecutionHistory("RECURRING_EXECUTION", "SUCCESS", 20)).thenReturn(logs);

		BaseResponse<List<ScheduledJobExecutionLogDTO>> response =
				controller.getExecutionHistory("RECURRING_EXECUTION", "SUCCESS", 20);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).hasSize(1);
		assertThat(response.getData().get(0).getId()).isEqualTo("log-1");
	}

	@Test
	@DisplayName("clearExecutionHistory invokes service and returns success message")
	void testClearExecutionHistory() {
		doNothing().when(schedulerService).clearExecutionHistory("ALL");

		BaseResponse<String> response = controller.clearExecutionHistory("ALL");

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).contains("cleared");
		verify(schedulerService, times(1)).clearExecutionHistory("ALL");
	}
}
