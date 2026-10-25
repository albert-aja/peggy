package com.peggy.business.infrastructure.telemetry.sla;

import com.peggy.business.infrastructure.telemetry.sla.controller.AdminSlaController;
import com.peggy.business.infrastructure.telemetry.sla.dto.ProbeSampleDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaConfigDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaSystemOverviewDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaTargetMetricsDTO;
import com.peggy.business.infrastructure.telemetry.sla.service.SlaProbeService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminSlaControllerTest {

	@Mock
	private SlaProbeService slaProbeService;

	private AdminSlaController controller;

	@BeforeEach
	void setUp() {
		controller = new AdminSlaController(slaProbeService);
	}

	@Test
	@DisplayName("getOverview returns BaseResponse with SLA system overview")
	void testGetOverview() {
		SlaSystemOverviewDTO mockOverview = SlaSystemOverviewDTO.builder()
				.overallStatus(SlaProbeStatus.HEALTHY)
				.overallUptimePercentage(99.98)
				.overallP50Ms(4.2)
				.overallP95Ms(22.5)
				.build();
		when(slaProbeService.getSystemOverview()).thenReturn(mockOverview);

		BaseResponse<SlaSystemOverviewDTO> response = controller.getOverview();

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getOverallStatus()).isEqualTo(SlaProbeStatus.HEALTHY);
		assertThat(response.getData().getOverallUptimePercentage()).isEqualTo(99.98);
		verify(slaProbeService, times(1)).getSystemOverview();
	}

	@Test
	@DisplayName("getTargets returns all infrastructure targets")
	void testGetTargets() {
		List<SlaTargetMetricsDTO> mockTargets = List.of(
				SlaTargetMetricsDTO.builder().target(SlaTarget.GATEWAY).displayName("API Gateway").build(),
				SlaTargetMetricsDTO.builder().target(SlaTarget.REDIS).displayName("Redis").build()
		);
		when(slaProbeService.getTargetMetrics()).thenReturn(mockTargets);

		BaseResponse<List<SlaTargetMetricsDTO>> response = controller.getTargets();

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).hasSize(2);
		verify(slaProbeService, times(1)).getTargetMetrics();
	}

	@Test
	@DisplayName("triggerProbe performs immediate synthetic cycle")
	void testTriggerProbe() {
		SlaSystemOverviewDTO mockOverview = SlaSystemOverviewDTO.builder()
				.overallStatus(SlaProbeStatus.HEALTHY)
				.totalProbesConducted(100)
				.build();
		when(slaProbeService.triggerSyntheticProbeCycle()).thenReturn(mockOverview);

		BaseResponse<SlaSystemOverviewDTO> response = controller.triggerProbe();

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getTotalProbesConducted()).isEqualTo(100);
		verify(slaProbeService, times(1)).triggerSyntheticProbeCycle();
	}

	@Test
	@DisplayName("getHistory returns filtered probe logs")
	void testGetHistory() {
		List<ProbeSampleDTO> mockHistory = List.of(
				ProbeSampleDTO.builder().id("1").target(SlaTarget.SUPABASE).latencyMs(5.2).build()
		);
		when(slaProbeService.listHistory(SlaTarget.SUPABASE, SlaProbeStatus.HEALTHY, 20)).thenReturn(mockHistory);

		BaseResponse<List<ProbeSampleDTO>> response = controller.getHistory(SlaTarget.SUPABASE, SlaProbeStatus.HEALTHY, 20);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).hasSize(1);
		verify(slaProbeService, times(1)).listHistory(SlaTarget.SUPABASE, SlaProbeStatus.HEALTHY, 20);
	}

	@Test
	@DisplayName("resetTelemetry clears buffers and returns ok")
	void testResetTelemetry() {
		BaseResponse<String> response = controller.resetTelemetry();

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData()).contains("reset");
		verify(slaProbeService, times(1)).resetTelemetry();
	}

	@Test
	@DisplayName("config endpoints read and write settings")
	void testConfigEndpoints() {
		SlaConfigDTO cfg = SlaConfigDTO.builder().probeIntervalSeconds(45).build();
		when(slaProbeService.getConfig()).thenReturn(cfg);
		when(slaProbeService.updateConfig(cfg)).thenReturn(cfg);

		BaseResponse<SlaConfigDTO> getResp = controller.getConfig();
		assertThat(getResp.getData().getProbeIntervalSeconds()).isEqualTo(45);

		BaseResponse<SlaConfigDTO> postResp = controller.updateConfig(cfg);
		assertThat(postResp.getData().getProbeIntervalSeconds()).isEqualTo(45);
	}
}
