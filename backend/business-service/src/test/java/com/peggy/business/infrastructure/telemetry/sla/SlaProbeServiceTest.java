package com.peggy.business.infrastructure.telemetry.sla;

import com.peggy.business.infrastructure.telemetry.sla.dto.ProbeSampleDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaConfigDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaSystemOverviewDTO;
import com.peggy.business.infrastructure.telemetry.sla.dto.SlaTargetMetricsDTO;
import com.peggy.business.infrastructure.telemetry.sla.service.impl.SlaProbeServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class SlaProbeServiceTest {

	private SlaProbeServiceImpl slaProbeService;

	@BeforeEach
	void setUp() {
		slaProbeService = new SlaProbeServiceImpl();
		slaProbeService.init();
	}

	@Test
	@DisplayName("computePercentile correctly calculates median and upper percentiles")
	void testComputePercentile() {
		List<Double> sample = Arrays.asList(10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0);

		double p50 = SlaProbeServiceImpl.computePercentile(sample, 50);
		double p95 = SlaProbeServiceImpl.computePercentile(sample, 95);
		double p99 = SlaProbeServiceImpl.computePercentile(sample, 99);

		assertThat(p50).isBetween(50.0, 60.0);
		assertThat(p95).isBetween(90.0, 100.0);
		assertThat(p99).isBetween(95.0, 100.0);

		// Edge cases
		assertThat(SlaProbeServiceImpl.computePercentile(Collections.emptyList(), 50)).isEqualTo(0.0);
		assertThat(SlaProbeServiceImpl.computePercentile(List.of(42.5), 95)).isEqualTo(42.5);
	}

	@Test
	@DisplayName("getSystemOverview aggregates all 4 infrastructure targets and computes uptime")
	void testGetSystemOverview() {
		SlaSystemOverviewDTO overview = slaProbeService.getSystemOverview();

		assertThat(overview).isNotNull();
		assertThat(overview.getTargets()).hasSize(4);
		assertThat(overview.getOverallUptimePercentage()).isGreaterThan(0.0);
		assertThat(overview.getOverallP50Ms()).isGreaterThanOrEqualTo(0.0);
		assertThat(overview.getOverallP95Ms()).isGreaterThanOrEqualTo(overview.getOverallP50Ms());
		assertThat(overview.getCycleIntervalSeconds()).isEqualTo(60);

		// Verify target types present
		List<SlaTarget> targets = overview.getTargets().stream()
				.map(SlaTargetMetricsDTO::getTarget)
				.toList();
		assertThat(targets).containsExactlyInAnyOrder(
				SlaTarget.GATEWAY,
				SlaTarget.BUSINESS_SERVICE,
				SlaTarget.REDIS,
				SlaTarget.SUPABASE
		);
	}

	@Test
	@DisplayName("triggerSyntheticProbeCycle increments total probe counters")
	void testTriggerSyntheticProbeCycle() {
		long countBefore = slaProbeService.getSystemOverview().getTotalProbesConducted();

		SlaSystemOverviewDTO result = slaProbeService.triggerSyntheticProbeCycle();

		assertThat(result).isNotNull();
		assertThat(result.getTotalProbesConducted()).isGreaterThan(countBefore);
	}

	@Test
	@DisplayName("listHistory returns recorded samples with optional target and status filter")
	void testListHistory() {
		List<ProbeSampleDTO> allHistory = slaProbeService.listHistory(null, null, 100);
		assertThat(allHistory).isNotEmpty();

		List<ProbeSampleDTO> redisHistory = slaProbeService.listHistory(SlaTarget.REDIS, null, 10);
		assertThat(redisHistory).isNotEmpty();
		assertThat(redisHistory).allMatch(s -> s.getTarget() == SlaTarget.REDIS);

		List<ProbeSampleDTO> healthyHistory = slaProbeService.listHistory(null, SlaProbeStatus.HEALTHY, 10);
		assertThat(healthyHistory).allMatch(s -> s.getStatus() == SlaProbeStatus.HEALTHY);
	}

	@Test
	@DisplayName("resetTelemetry clears buffers and re-seeds baseline data")
	void testResetTelemetry() {
		slaProbeService.resetTelemetry();

		SlaSystemOverviewDTO overview = slaProbeService.getSystemOverview();
		assertThat(overview).isNotNull();
		assertThat(overview.getTargets()).hasSize(4);
		assertThat(overview.getTotalProbesConducted()).isGreaterThan(0);
	}

	@Test
	@DisplayName("updateConfig modifies runtime SLA thresholds")
	void testUpdateConfig() {
		SlaConfigDTO newConfig = SlaConfigDTO.builder()
				.probeIntervalSeconds(30)
				.warningP95ThresholdMs(120.0)
				.criticalP99ThresholdMs(300.0)
				.targetUptimePercentage(99.95)
				.daemonEnabled(false)
				.build();

		SlaConfigDTO updated = slaProbeService.updateConfig(newConfig);

		assertThat(updated.getProbeIntervalSeconds()).isEqualTo(30);
		assertThat(updated.getWarningP95ThresholdMs()).isEqualTo(120.0);
		assertThat(updated.getCriticalP99ThresholdMs()).isEqualTo(300.0);
		assertThat(updated.getTargetUptimePercentage()).isEqualTo(99.95);
		assertThat(updated.isDaemonEnabled()).isFalse();
	}
}
