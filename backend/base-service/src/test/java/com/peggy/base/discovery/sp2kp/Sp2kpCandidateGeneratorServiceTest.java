package com.peggy.base.discovery.sp2kp;

import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.enums.ConfidenceLevel;
import com.peggy.base.discovery.sp2kp.enums.DiscoverySource;
import com.peggy.base.discovery.sp2kp.service.Sp2kpCandidateGeneratorService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class Sp2kpCandidateGeneratorServiceTest {

	private Sp2kpDiscoveryProperties properties;
	private Sp2kpCandidateGeneratorService service;

	@BeforeEach
	void setUp() {
		properties = new Sp2kpDiscoveryProperties();
		service = new Sp2kpCandidateGeneratorService(properties);
	}

	@Test
	@DisplayName("Should return empty list when candidate generation is disabled by configuration")
	void testDisabledByDefault() {
		properties.setCandidateGenerationEnabled(false);
		List<DiscoveredCandidate> candidates = service.generateCandidates(List.of("/report/api/average-price/test"));
		assertThat(candidates).isEmpty();
	}

	@Test
	@DisplayName("Should generate bounded candidates with LOW confidence when enabled")
	void testEnabledBoundedGeneration() {
		properties.setCandidateGenerationEnabled(true);
		List<DiscoveredCandidate> candidates = service.generateCandidates(List.of("/report/api/average-price/generate-perbandingan-harga"));

		assertThat(candidates).isNotEmpty();
		assertThat(candidates.size()).isLessThanOrEqualTo(20);

		for (DiscoveredCandidate c : candidates) {
			assertThat(c.getDiscoverySource()).isEqualTo(DiscoverySource.CANDIDATE_GENERATION);
			assertThat(c.getConfidence()).isEqualTo(ConfidenceLevel.LOW);
			assertThat(c.getPath()).startsWith("/report/api/");
		}
	}
}
