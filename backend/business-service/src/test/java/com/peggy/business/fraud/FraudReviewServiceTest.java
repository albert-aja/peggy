package com.peggy.business.fraud;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.fraud.dto.FraudAlertDTO;
import com.peggy.business.fraud.dto.FraudAlertUploadItemDTO;
import com.peggy.business.fraud.dto.FraudAlertUploadResponse;
import com.peggy.business.fraud.dto.FraudSignalDTO;
import com.peggy.business.fraud.entity.FraudAlert;
import com.peggy.business.fraud.entity.FraudAlertEvent;
import com.peggy.business.fraud.mapper.FraudAlertEventMapper;
import com.peggy.business.fraud.mapper.FraudAlertMapper;
import com.peggy.business.fraud.model.FraudReviewAction;
import com.peggy.business.fraud.service.impl.FraudReviewServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class FraudReviewServiceTest {

	@Mock
	private FraudAlertMapper alertMapper;

	@Mock
	private FraudAlertEventMapper eventMapper;

	private FraudReviewServiceImpl service;

	@BeforeEach
	void setUp() {
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, FraudAlert.class);
		TableInfoHelper.initTableInfo(assistant, FraudAlertEvent.class);

		service = new FraudReviewServiceImpl(alertMapper, eventMapper, new ObjectMapper());

		when(alertMapper.insert(any(FraudAlert.class))).thenAnswer(inv -> {
			((FraudAlert) inv.getArgument(0)).setId(900L);
			return 1;
		});
		when(alertMapper.updateById(any(FraudAlert.class))).thenReturn(1);
		when(alertMapper.selectList(any())).thenReturn(Collections.emptyList());
		when(eventMapper.selectList(any())).thenReturn(Collections.emptyList());
	}

	private static FraudAlertUploadItemDTO item(String clientId, int score) {
		return FraudAlertUploadItemDTO.builder()
				.clientAlertId(clientId)
				.transactionRef("tx-1")
				.title("Unknown Store")
				.amount(new BigDecimal("5000.00"))
				.riskLevel("high")
				.riskScore(score)
				.reasons(List.of("Amount is far above your usual spending"))
				.signals(List.of(FraudSignalDTO.builder()
						.code("amount_outlier").points(40).message("Amount outlier").build()))
				.detectedAt(LocalDateTime.now().minusMinutes(5))
				.build();
	}

	private static FraudAlert stored(String status) {
		return FraudAlert.builder()
				.userId(7L)
				.clientAlertId("c-1")
				.title("Unknown Store")
				.amount(BigDecimal.TEN)
				.riskLevel("HIGH")
				.riskScore(80)
				.reviewStatus(status)
				.detectedAt(LocalDateTime.now().minusHours(1))
				.build();
	}

	// ------------------------------------------------------------------ ingest

	@Test
	@DisplayName("Valid upload is stored as PENDING with a RECEIVED audit event")
	void ingestStoresPendingAlert() {
		FraudAlertUploadResponse res = service.ingestAlerts(7L, List.of(item("c-1", 85)));

		assertEquals(1, res.getAccepted());
		assertEquals(0, res.getDuplicates());
		assertEquals(0, res.getRejected());
		assertEquals(List.of("c-1"), res.getHandledClientAlertIds());

		ArgumentCaptor<FraudAlert> captor = ArgumentCaptor.forClass(FraudAlert.class);
		verify(alertMapper).insert(captor.capture());
		FraudAlert saved = captor.getValue();
		assertEquals(7L, saved.getUserId());
		assertEquals("PENDING", saved.getReviewStatus());
		assertEquals("HIGH", saved.getRiskLevel());
		assertEquals(85, saved.getRiskScore());
		assertTrue(saved.getSignals().contains("AMOUNT_OUTLIER"), "signal codes are upper-cased");

		ArgumentCaptor<FraudAlertEvent> ev = ArgumentCaptor.forClass(FraudAlertEvent.class);
		verify(eventMapper).insert(ev.capture());
		assertEquals("RECEIVED", ev.getValue().getAction());
		assertEquals(900L, ev.getValue().getAlertId());
	}

	@Test
	@DisplayName("Already-stored alert is reported as duplicate and never re-inserted")
	void ingestIsIdempotent() {
		when(alertMapper.selectList(any())).thenReturn(List.of(stored("PENDING")));

		FraudAlertUploadResponse res = service.ingestAlerts(7L, List.of(item("c-1", 85)));

		assertEquals(0, res.getAccepted());
		assertEquals(1, res.getDuplicates());
		assertEquals(List.of("c-1"), res.getHandledClientAlertIds());
		verify(alertMapper, never()).insert(any(FraudAlert.class));
		verify(eventMapper, never()).insert(any(FraudAlertEvent.class));
	}

	@Test
	@DisplayName("Same alert twice in one batch is stored once")
	void ingestDeduplicatesWithinBatch() {
		FraudAlertUploadResponse res = service.ingestAlerts(7L, List.of(item("c-1", 85), item("c-1", 85)));

		assertEquals(1, res.getAccepted());
		assertEquals(1, res.getDuplicates());
		verify(alertMapper, times(1)).insert(any(FraudAlert.class));
	}

	@Test
	@DisplayName("Invalid items are rejected individually without failing the batch")
	void ingestRejectsInvalidItems() {
		FraudAlertUploadItemDTO noScore = item("c-no-score", 50);
		noScore.setRiskScore(null);
		FraudAlertUploadItemDTO blankId = item("   ", 50);
		FraudAlertUploadItemDTO negative = item("c-neg", 50);
		negative.setAmount(new BigDecimal("-1"));
		FraudAlertUploadItemDTO tooLongId = item("x".repeat(65), 50);

		List<FraudAlertUploadItemDTO> batch = new ArrayList<>(List.of(
				noScore, blankId, negative, tooLongId, item("c-ok", 70)));
		batch.add(null);

		FraudAlertUploadResponse res = service.ingestAlerts(7L, batch);

		assertEquals(1, res.getAccepted());
		assertEquals(5, res.getRejected());
		// invalid-but-identifiable alerts are "handled" so the device stops retrying them
		assertTrue(res.getHandledClientAlertIds().containsAll(List.of("c-no-score", "c-neg", "c-ok")));
		assertFalse(res.getHandledClientAlertIds().contains("   "));
		verify(alertMapper, times(1)).insert(any(FraudAlert.class));
	}

	@Test
	@DisplayName("Score is clamped, bad level derived from score, text and lists are bounded")
	void ingestSanitisesPayload() {
		FraudAlertUploadItemDTO big = item("c-big", 500);
		big.setRiskLevel("bogus");
		big.setTitle("t".repeat(400));
		big.setReasons(IntStream.range(0, 30).mapToObj(i -> "reason " + i).toList());
		big.setSignals(IntStream.range(0, 30)
				.mapToObj(i -> FraudSignalDTO.builder().code("S" + i).points(999).build()).toList());
		big.setDetectedAt(LocalDateTime.now().plusYears(5));

		FraudAlert out = service.normalize(7L, big);

		assertNotNull(out);
		assertEquals(100, out.getRiskScore());
		assertEquals("HIGH", out.getRiskLevel());
		assertEquals(255, out.getTitle().length());
		assertFalse(out.getDetectedAt().isAfter(LocalDateTime.now().plusDays(1)), "future timestamps are reset");
		FraudAlertDTO dto = service.toDTO(out, false);
		assertEquals(10, dto.getReasons().size());
		assertEquals(10, dto.getSignals().size());
		assertEquals(100, dto.getSignals().get(0).getPoints());
	}

	@Test
	@DisplayName("Oversized batch and missing identity are rejected outright")
	void ingestGuards() {
		List<FraudAlertUploadItemDTO> tooMany = IntStream.range(0, 51)
				.mapToObj(i -> item("c-" + i, 60)).toList();
		assertThrows(BusinessException.class, () -> service.ingestAlerts(7L, tooMany));
		assertThrows(BusinessException.class, () -> service.ingestAlerts(null, List.of(item("c-1", 60))));

		FraudAlertUploadResponse empty = service.ingestAlerts(7L, Collections.emptyList());
		assertEquals(0, empty.getAccepted());
	}

	// ------------------------------------------------------------------ review

	@Test
	@DisplayName("Confirming a pending alert records reviewer, timestamp, note and audit event")
	void confirmPendingAlert() {
		FraudAlert alert = stored("PENDING");
		alert.setId(1L);
		when(alertMapper.selectById(1L)).thenReturn(alert);

		FraudAlertDTO dto = service.applyReview(1L, FraudReviewAction.CONFIRM_FRAUD, "alice", "  Matches stolen-card pattern ");

		assertEquals("CONFIRMED_FRAUD", dto.getReviewStatus());
		assertEquals("alice", dto.getReviewedBy());
		assertEquals("Matches stolen-card pattern", dto.getReviewNote());
		assertNotNull(dto.getReviewedAt());

		ArgumentCaptor<FraudAlertEvent> ev = ArgumentCaptor.forClass(FraudAlertEvent.class);
		verify(eventMapper).insert(ev.capture());
		assertEquals("CONFIRM_FRAUD", ev.getValue().getAction());
		assertEquals("PENDING", ev.getValue().getPreviousStatus());
		assertEquals("CONFIRMED_FRAUD", ev.getValue().getNewStatus());
	}

	@Test
	@DisplayName("A review note is mandatory and bounded")
	void reviewRequiresNote() {
		FraudAlert alert = stored("PENDING");
		alert.setId(1L);
		when(alertMapper.selectById(1L)).thenReturn(alert);

		assertEquals("NOTE_REQUIRED", assertThrows(BusinessException.class,
				() -> service.applyReview(1L, FraudReviewAction.MARK_FALSE_POSITIVE, "alice", "   ")).getCode());
		assertEquals("NOTE_REQUIRED", assertThrows(BusinessException.class,
				() -> service.applyReview(1L, FraudReviewAction.MARK_FALSE_POSITIVE, "alice", null)).getCode());
		assertEquals("NOTE_TOO_LONG", assertThrows(BusinessException.class,
				() -> service.applyReview(1L, FraudReviewAction.MARK_FALSE_POSITIVE, "alice", "n".repeat(501))).getCode());
		verify(alertMapper, never()).updateById(any(FraudAlert.class));
	}

	@Test
	@DisplayName("Invalid transitions are refused")
	void invalidTransitions() {
		FraudAlert decided = stored("FALSE_POSITIVE");
		decided.setId(2L);
		when(alertMapper.selectById(2L)).thenReturn(decided);
		FraudAlert pending = stored("PENDING");
		pending.setId(3L);
		when(alertMapper.selectById(3L)).thenReturn(pending);

		assertEquals("ALREADY_IN_STATE", assertThrows(BusinessException.class,
				() -> service.applyReview(2L, FraudReviewAction.MARK_FALSE_POSITIVE, "a", "again")).getCode());
		assertEquals("INVALID_TRANSITION", assertThrows(BusinessException.class,
				() -> service.applyReview(2L, FraudReviewAction.ESCALATE, "a", "second opinion")).getCode());
		assertEquals("INVALID_TRANSITION", assertThrows(BusinessException.class,
				() -> service.applyReview(3L, FraudReviewAction.REOPEN, "a", "nothing to reopen")).getCode());
	}

	@Test
	@DisplayName("Decided alert can be reopened, which stamps reviewedAt so devices see the change")
	void reopenDecidedAlert() {
		FraudAlert decided = stored("CONFIRMED_FRAUD");
		decided.setId(4L);
		decided.setReviewedAt(LocalDateTime.now().minusDays(1));
		LocalDateTime before = decided.getReviewedAt();
		when(alertMapper.selectById(4L)).thenReturn(decided);

		FraudAlertDTO dto = service.applyReview(4L, FraudReviewAction.REOPEN, "bob", "New evidence");

		assertEquals("PENDING", dto.getReviewStatus());
		assertTrue(dto.getReviewedAt().isAfter(before));
	}

	@Test
	@DisplayName("Unknown alert raises not-found")
	void unknownAlert() {
		when(alertMapper.selectById(99L)).thenReturn(null);
		assertEquals("FRAUD_ALERT_NOT_FOUND", assertThrows(BusinessException.class,
				() -> service.applyReview(99L, FraudReviewAction.ESCALATE, "a", "x")).getCode());
		assertThrows(BusinessException.class, () -> service.getAlertDetail(99L));
	}

	// ------------------------------------------------------------------ reads & helpers

	@Test
	@DisplayName("Verdict poll returns only the caller's alerts and nothing without identity")
	void verdictsMapping() {
		assertTrue(service.getVerdicts(null, null).isEmpty());

		FraudAlert decided = stored("FALSE_POSITIVE");
		decided.setReviewedAt(LocalDateTime.now());
		decided.setReviewNote("Regular supplier");
		when(alertMapper.selectList(any())).thenReturn(List.of(decided));

		var verdicts = service.getVerdicts(7L, LocalDateTime.now().minusDays(1));
		assertEquals(1, verdicts.size());
		assertEquals("c-1", verdicts.get(0).getClientAlertId());
		assertEquals("FALSE_POSITIVE", verdicts.get(0).getReviewStatus());
	}

	@Test
	@DisplayName("False-positive rate is null before any decision and rounded to one decimal after")
	void falsePositiveRate() {
		assertNull(FraudReviewServiceImpl.falsePositiveRate(0, 0));
		assertEquals(75.0, FraudReviewServiceImpl.falsePositiveRate(3, 1));
		assertEquals(33.3, FraudReviewServiceImpl.falsePositiveRate(1, 2));
		assertEquals(0.0, FraudReviewServiceImpl.falsePositiveRate(0, 5));
	}

	@Test
	@DisplayName("Review action path segments resolve case-insensitively")
	void actionPathSegments() {
		assertEquals(FraudReviewAction.CONFIRM_FRAUD, FraudReviewAction.fromPathSegment("confirm-fraud").orElseThrow());
		assertEquals(FraudReviewAction.MARK_FALSE_POSITIVE, FraudReviewAction.fromPathSegment("FALSE-POSITIVE").orElseThrow());
		assertEquals(FraudReviewAction.ESCALATE, FraudReviewAction.fromPathSegment("escalate").orElseThrow());
		assertEquals(FraudReviewAction.REOPEN, FraudReviewAction.fromPathSegment("reopen").orElseThrow());
		assertTrue(FraudReviewAction.fromPathSegment("delete").isEmpty());
	}
}
