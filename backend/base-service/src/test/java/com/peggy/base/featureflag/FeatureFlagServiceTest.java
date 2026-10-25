package com.peggy.base.featureflag;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.featureflag.dto.*;
import com.peggy.base.featureflag.entity.FeatureFlag;
import com.peggy.base.featureflag.mapper.FeatureFlagAuditLogMapper;
import com.peggy.base.featureflag.mapper.FeatureFlagMapper;
import com.peggy.base.featureflag.service.impl.FeatureFlagServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class FeatureFlagServiceTest {

	@Mock
	private FeatureFlagMapper featureFlagMapper;

	@Mock
	private FeatureFlagAuditLogMapper auditLogMapper;

	@Spy
	private ObjectMapper objectMapper = new ObjectMapper();

	@InjectMocks
	private FeatureFlagServiceImpl featureFlagService;

	private FeatureFlag ocrFlag;
	private FeatureFlag copilotFlag;
	private FeatureFlag cryptoFlag;

	@BeforeEach
	void setUp() {
		ocrFlag = new FeatureFlag();
		ocrFlag.setId(1L);
		ocrFlag.setKey("ocr_receipt_parsing");
		ocrFlag.setName("OCR Receipt Parsing");
		ocrFlag.setCategory("AI_ML");
		ocrFlag.setEnabled(true);
		ocrFlag.setRolloutPercentage(100);
		ocrFlag.setTargetAudience("ALL");
		ocrFlag.setMinAppVersion("1.0.0");
		ocrFlag.setClientPlatforms("ALL");
		ocrFlag.setPayloadJson("{\"ocr_engine\":\"gemini_vision_and_regex\"}");
		ocrFlag.setIsSticky(true);

		copilotFlag = new FeatureFlag();
		copilotFlag.setId(2L);
		copilotFlag.setKey("gemini_copilot");
		copilotFlag.setName("Gemini AI Copilot");
		copilotFlag.setCategory("AI_ML");
		copilotFlag.setEnabled(true);
		copilotFlag.setRolloutPercentage(100);
		copilotFlag.setTargetAudience("ALL");
		copilotFlag.setMinAppVersion("1.0.0");
		copilotFlag.setClientPlatforms("ALL");
		copilotFlag.setPayloadJson("{\"model\":\"gemini-2.0-flash\"}");
		copilotFlag.setIsSticky(true);

		cryptoFlag = new FeatureFlag();
		cryptoFlag.setId(3L);
		cryptoFlag.setKey("live_crypto_tickers");
		cryptoFlag.setName("Live Crypto Tickers");
		cryptoFlag.setCategory("MARKET_DATA");
		cryptoFlag.setEnabled(true);
		cryptoFlag.setRolloutPercentage(50);
		cryptoFlag.setTargetAudience("ALL");
		cryptoFlag.setMinAppVersion("1.0.0");
		cryptoFlag.setClientPlatforms("ALL");
		cryptoFlag.setPayloadJson("{\"supported_assets\":[\"BTC\",\"ETH\"]}");
		cryptoFlag.setIsSticky(true);
	}

	@Test
	@DisplayName("Toggle master kill-switch changes flag state and records audit log")
	void testToggleFlag() {
		when(featureFlagMapper.selectById(1L)).thenReturn(ocrFlag);
		when(featureFlagMapper.updateById(any(FeatureFlag.class))).thenReturn(1);

		FeatureFlagToggleRequest request = new FeatureFlagToggleRequest();
		request.setEnabled(false);
		request.setReason("Emergency disable for OCR latency");

		FeatureFlagDTO updated = featureFlagService.toggleFlag(1L, request, "admin");

		assertNotNull(updated);
		assertFalse(updated.getEnabled());
		verify(featureFlagMapper).updateById(ocrFlag);
		verify(auditLogMapper).insert(any(com.peggy.base.featureflag.entity.FeatureFlagAuditLog.class));
	}

	@Test
	@DisplayName("Rollout percentage slider update adjusts rollout")
	void testUpdateRollout() {
		when(featureFlagMapper.selectById(3L)).thenReturn(cryptoFlag);
		when(featureFlagMapper.updateById(any(FeatureFlag.class))).thenReturn(1);

		FeatureFlagRolloutRequest request = new FeatureFlagRolloutRequest();
		request.setRolloutPercentage(80);
		request.setReason("Canary expansion");

		FeatureFlagDTO updated = featureFlagService.updateRollout(3L, request, "admin");

		assertNotNull(updated);
		assertEquals(80, updated.getRolloutPercentage());
		verify(featureFlagMapper).updateById(cryptoFlag);
		verify(auditLogMapper).insert(any(com.peggy.base.featureflag.entity.FeatureFlagAuditLog.class));
	}

	@Test
	@DisplayName("Client evaluation produces deterministic flag map and payloads")
	void testClientEvaluation() {
		when(featureFlagMapper.selectList(any())).thenReturn(List.of(ocrFlag, copilotFlag, cryptoFlag));

		ClientEvaluationResponse response = featureFlagService.evaluateForClient("usr_test_101", "ANDROID", "1.0.0", false);

		assertNotNull(response);
		assertEquals("ANDROID", response.getClientPlatform());
		assertTrue(response.getFlags().containsKey("ocr_receipt_parsing"));
		assertTrue(response.getFlags().containsKey("gemini_copilot"));
		assertTrue(response.getFlags().containsKey("live_crypto_tickers"));
		assertTrue(response.getFlags().get("ocr_receipt_parsing"));
		assertTrue(response.getFlags().get("gemini_copilot"));
	}

	@Test
	@DisplayName("Cohort simulation probe computes CRC32 bucket and eligibility")
	void testSimulationProbe() {
		when(featureFlagMapper.selectList(any())).thenReturn(List.of(ocrFlag, copilotFlag, cryptoFlag));

		FeatureFlagSimulationRequest request = new FeatureFlagSimulationRequest();
		request.setUserId("usr_sim_42");
		request.setClientPlatform("ANDROID");
		request.setAppVersion("1.0.0");

		FeatureFlagSimulationResult result = featureFlagService.simulate(request);

		assertNotNull(result);
		assertEquals(3, result.getTotalFlagsEvaluated());
		assertEquals(3, result.getEvaluations().size());
		assertTrue(result.getEvaluations().stream().anyMatch(e -> e.getFlagKey().equals("ocr_receipt_parsing") && e.isEnabled()));
	}

	@Test
	@DisplayName("Summary stats compute correct bucket counts")
	void testGetSummaryStats() {
		when(featureFlagMapper.selectList(any())).thenReturn(List.of(ocrFlag, copilotFlag, cryptoFlag));

		Map<String, Object> stats = featureFlagService.getSummaryStats();

		assertNotNull(stats);
		assertEquals(3L, stats.get("totalFlags"));
		assertEquals(2L, stats.get("activeFullRollout"));
		assertEquals(1L, stats.get("phasedRollout"));
		assertEquals(0L, stats.get("killSwitched"));
	}
}
