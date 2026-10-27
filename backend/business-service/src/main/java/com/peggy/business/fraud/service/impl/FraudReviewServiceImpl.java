package com.peggy.business.fraud.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.fraud.dto.FraudAlertDTO;
import com.peggy.business.fraud.dto.FraudAlertEventDTO;
import com.peggy.business.fraud.dto.FraudAlertUploadItemDTO;
import com.peggy.business.fraud.dto.FraudAlertUploadResponse;
import com.peggy.business.fraud.dto.FraudReviewSummaryDTO;
import com.peggy.business.fraud.dto.FraudSignalDTO;
import com.peggy.business.fraud.dto.FraudVerdictDTO;
import com.peggy.business.fraud.entity.FraudAlert;
import com.peggy.business.fraud.entity.FraudAlertEvent;
import com.peggy.business.fraud.mapper.FraudAlertEventMapper;
import com.peggy.business.fraud.mapper.FraudAlertMapper;
import com.peggy.business.fraud.model.FraudReviewAction;
import com.peggy.business.fraud.model.FraudReviewStatus;
import com.peggy.business.fraud.service.FraudReviewService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class FraudReviewServiceImpl implements FraudReviewService {

	static final int MAX_TITLE = 255;
	static final int MAX_TEXT = 500;
	static final int MAX_REASONS = 10;
	static final int MAX_SIGNALS = 10;
	static final int MAX_CLIENT_ID = 64;
	static final int MAX_REF = 100;
	static final int MAX_PAGE_SIZE = 100;
	static final int MAX_VERDICTS = 200;
	/** NUMERIC(20,2) holds up to 18 integer digits; stay well below. */
	static final BigDecimal MAX_AMOUNT = new BigDecimal("1000000000000000");

	private static final TypeReference<List<FraudSignalDTO>> SIGNAL_LIST = new TypeReference<>() { };
	private static final TypeReference<List<String>> STRING_LIST = new TypeReference<>() { };

	private final FraudAlertMapper alertMapper;
	private final FraudAlertEventMapper eventMapper;
	private final ObjectMapper objectMapper;

	// ------------------------------------------------------------------ ingestion

	/**
	 * Note: a concurrent upload of the very same alert from the same user can hit the unique index
	 * and fail this request. The device keeps the alert unsynced and retries; the retry then sees the
	 * stored row and reports it as a duplicate, so no data is lost or double counted.
	 * <p>
	 * {@code handledClientAlertIds} lists every alert the device can stop retrying: newly stored,
	 * already stored, and permanently invalid ones (those are also counted in {@code rejected}).
	 */
	@Override
	@Transactional(rollbackFor = Exception.class)
	public FraudAlertUploadResponse ingestAlerts(Long userId, List<FraudAlertUploadItemDTO> items) {
		if (userId == null) {
			throw new BusinessException("USER_REQUIRED", "User identity is required to upload fraud alerts");
		}
		if (items == null || items.isEmpty()) {
			return FraudAlertUploadResponse.builder()
					.accepted(0).duplicates(0).rejected(0).handledClientAlertIds(Collections.emptyList())
					.build();
		}
		if (items.size() > MAX_UPLOAD_BATCH) {
			throw new BusinessException("TOO_MANY_ALERTS",
					"At most " + MAX_UPLOAD_BATCH + " alerts may be uploaded per request");
		}

		List<FraudAlert> candidates = new ArrayList<>();
		Set<String> seenInBatch = new HashSet<>();
		Set<String> handled = new LinkedHashSet<>();
		int rejected = 0;
		int duplicates = 0;

		for (FraudAlertUploadItemDTO item : items) {
			String clientId = item == null ? null : cleanClientId(item.getClientAlertId());
			if (clientId != null) {
				handled.add(clientId);
			}
			FraudAlert alert = normalize(userId, item);
			if (alert == null) {
				rejected++;
				continue;
			}
			if (!seenInBatch.add(alert.getClientAlertId())) {
				duplicates++;
				continue;
			}
			candidates.add(alert);
		}

		Set<String> existing = candidates.isEmpty()
				? Collections.emptySet()
				: alertMapper.selectList(new LambdaQueryWrapper<FraudAlert>()
						.eq(FraudAlert::getUserId, userId)
						.in(FraudAlert::getClientAlertId,
								candidates.stream().map(FraudAlert::getClientAlertId).toList()))
				.stream().map(FraudAlert::getClientAlertId).collect(Collectors.toSet());

		int accepted = 0;
		for (FraudAlert alert : candidates) {
			if (existing.contains(alert.getClientAlertId())) {
				duplicates++;
				continue;
			}
			alertMapper.insert(alert);
			recordEvent(alert.getId(), "DEVICE_" + userId, "RECEIVED", null,
					FraudReviewStatus.PENDING.name(), "Uploaded by device");
			accepted++;
		}

		return FraudAlertUploadResponse.builder()
				.accepted(accepted)
				.duplicates(duplicates)
				.rejected(rejected)
				.handledClientAlertIds(new ArrayList<>(handled))
				.build();
	}

	/** Returns a sanitised entity or {@code null} when the item must be rejected. */
	public FraudAlert normalize(Long userId, FraudAlertUploadItemDTO item) {
		if (item == null || item.getRiskScore() == null) {
			return null;
		}
		String clientId = cleanClientId(item.getClientAlertId());
		if (clientId == null) {
			return null;
		}
		BigDecimal amount = item.getAmount() == null ? BigDecimal.ZERO : item.getAmount();
		if (amount.signum() < 0 || amount.compareTo(MAX_AMOUNT) > 0) {
			return null;
		}

		int score = Math.max(0, Math.min(100, item.getRiskScore()));
		String level = normalizeLevel(item.getRiskLevel(), score);

		List<String> reasons = new ArrayList<>();
		if (item.getReasons() != null) {
			for (String r : item.getReasons()) {
				String t = trim(r, MAX_TEXT);
				if (t != null && reasons.size() < MAX_REASONS) {
					reasons.add(t);
				}
			}
		}

		List<FraudSignalDTO> signals = new ArrayList<>();
		if (item.getSignals() != null) {
			for (FraudSignalDTO s : item.getSignals()) {
				if (s == null || signals.size() >= MAX_SIGNALS) {
					continue;
				}
				String code = trim(s.getCode(), 50);
				if (code == null) {
					continue;
				}
				int points = s.getPoints() == null ? 0 : Math.max(0, Math.min(100, s.getPoints()));
				signals.add(FraudSignalDTO.builder()
						.code(code.toUpperCase(Locale.ROOT))
						.points(points)
						.message(trim(s.getMessage(), MAX_TEXT))
						.build());
			}
		}

		LocalDateTime now = LocalDateTime.now();
		LocalDateTime detectedAt = item.getDetectedAt();
		if (detectedAt == null || detectedAt.isAfter(now.plusDays(1))) {
			detectedAt = now;
		}

		String title = trim(item.getTitle(), MAX_TITLE);

		return FraudAlert.builder()
				.userId(userId)
				.clientAlertId(clientId)
				.transactionRef(trim(item.getTransactionRef(), MAX_REF))
				.title(title == null ? "(untitled)" : title)
				.amount(amount)
				.riskLevel(level)
				.riskScore(score)
				.signals(toJson(signals))
				.reasons(toJson(reasons))
				.detectedAt(detectedAt)
				.reviewStatus(FraudReviewStatus.PENDING.name())
				.build();
	}

	/** Trimmed client alert id, or {@code null} when blank or longer than {@value #MAX_CLIENT_ID} chars. */
	private static String cleanClientId(String id) {
		String t = trim(id, MAX_CLIENT_ID + 1);
		return t != null && t.length() <= MAX_CLIENT_ID ? t : null;
	}

	private static String normalizeLevel(String level, int score) {
		if (level != null) {
			String up = level.trim().toUpperCase(Locale.ROOT);
			if (up.equals("LOW") || up.equals("MEDIUM") || up.equals("HIGH")) {
				return up;
			}
		}
		return score >= 60 ? "HIGH" : score >= 30 ? "MEDIUM" : "LOW";
	}

	private static String trim(String value, int max) {
		if (value == null) {
			return null;
		}
		String t = value.trim();
		if (t.isEmpty()) {
			return null;
		}
		return t.length() > max ? t.substring(0, max) : t;
	}

	// ------------------------------------------------------------------ device read side

	@Override
	public List<FraudVerdictDTO> getVerdicts(Long userId, LocalDateTime since) {
		if (userId == null) {
			return Collections.emptyList();
		}
		LambdaQueryWrapper<FraudAlert> wrapper = new LambdaQueryWrapper<FraudAlert>()
				.eq(FraudAlert::getUserId, userId)
				.isNotNull(FraudAlert::getReviewedAt)
				.gt(since != null, FraudAlert::getReviewedAt, since)
				.orderByAsc(FraudAlert::getReviewedAt)
				.last("LIMIT " + MAX_VERDICTS);
		return alertMapper.selectList(wrapper).stream()
				.map(a -> FraudVerdictDTO.builder()
						.clientAlertId(a.getClientAlertId())
						.reviewStatus(a.getReviewStatus())
						.reviewNote(a.getReviewNote())
						.reviewedAt(a.getReviewedAt())
						.build())
				.toList();
	}

	// ------------------------------------------------------------------ admin read side

	@Override
	public Page<FraudAlertDTO> queryAlerts(Long userId, String reviewStatus, String riskLevel, Integer minScore,
			String query, String sort, int page, int size) {
		int safePage = Math.max(1, page);
		int safeSize = Math.max(1, Math.min(MAX_PAGE_SIZE, size));

		LambdaQueryWrapper<FraudAlert> wrapper = new LambdaQueryWrapper<>();
		wrapper.eq(userId != null, FraudAlert::getUserId, userId);

		String status = normalizeFilter(reviewStatus);
		if (status != null) {
			if ("ACTIVE".equals(status)) {
				wrapper.in(FraudAlert::getReviewStatus,
						FraudReviewStatus.PENDING.name(), FraudReviewStatus.ESCALATED.name());
			} else {
				wrapper.eq(FraudAlert::getReviewStatus, status);
			}
		}
		String level = normalizeFilter(riskLevel);
		wrapper.eq(level != null, FraudAlert::getRiskLevel, level);
		wrapper.ge(minScore != null, FraudAlert::getRiskScore, minScore);

		if (query != null && !query.isBlank()) {
			String q = query.trim();
			wrapper.and(w -> w.like(FraudAlert::getTitle, q)
					.or().like(FraudAlert::getTransactionRef, q)
					.or().like(FraudAlert::getClientAlertId, q));
		}

		if ("recent".equalsIgnoreCase(sort)) {
			wrapper.orderByDesc(FraudAlert::getDetectedAt);
		} else {
			// Review-queue order: riskiest first, then oldest first so nothing starves.
			wrapper.orderByDesc(FraudAlert::getRiskScore).orderByAsc(FraudAlert::getDetectedAt);
		}

		Page<FraudAlert> result = alertMapper.selectPage(new Page<>(safePage, safeSize), wrapper);
		Page<FraudAlertDTO> dtoPage = new Page<>(result.getCurrent(), result.getSize(), result.getTotal());
		dtoPage.setRecords(result.getRecords().stream().map(a -> toDTO(a, false)).toList());
		return dtoPage;
	}

	@Override
	public FraudAlertDTO getAlertDetail(Long alertId) {
		return toDTO(requireAlert(alertId), true);
	}

	@Override
	public FraudReviewSummaryDTO getSummary() {
		long pending = countByStatus(FraudReviewStatus.PENDING);
		long escalated = countByStatus(FraudReviewStatus.ESCALATED);
		long confirmed = countByStatus(FraudReviewStatus.CONFIRMED_FRAUD);
		long falsePositive = countByStatus(FraudReviewStatus.FALSE_POSITIVE);

		long pendingHigh = countActiveByLevel("HIGH");
		long pendingMedium = countActiveByLevel("MEDIUM");
		long pendingLow = countActiveByLevel("LOW");

		FraudAlert oldest = alertMapper.selectOne(new LambdaQueryWrapper<FraudAlert>()
				.eq(FraudAlert::getReviewStatus, FraudReviewStatus.PENDING.name())
				.orderByAsc(FraudAlert::getDetectedAt)
				.last("LIMIT 1"));

		return FraudReviewSummaryDTO.builder()
				.pendingCount(pending)
				.pendingHighCount(pendingHigh)
				.pendingMediumCount(pendingMedium)
				.pendingLowCount(pendingLow)
				.escalatedCount(escalated)
				.confirmedFraudCount(confirmed)
				.falsePositiveCount(falsePositive)
				.falsePositiveRatePct(falsePositiveRate(falsePositive, confirmed))
				.oldestPendingAt(oldest != null ? oldest.getDetectedAt() : null)
				.build();
	}

	public static Double falsePositiveRate(long falsePositive, long confirmed) {
		long reviewed = falsePositive + confirmed;
		if (reviewed == 0) {
			return null;
		}
		return Math.round(falsePositive * 1000.0 / reviewed) / 10.0;
	}

	private long countByStatus(FraudReviewStatus status) {
		return alertMapper.selectCount(new LambdaQueryWrapper<FraudAlert>()
				.eq(FraudAlert::getReviewStatus, status.name()));
	}

	/** Alerts of a level that still need a decision (PENDING or ESCALATED). */
	private long countActiveByLevel(String level) {
		return alertMapper.selectCount(new LambdaQueryWrapper<FraudAlert>()
				.eq(FraudAlert::getRiskLevel, level)
				.in(FraudAlert::getReviewStatus,
						FraudReviewStatus.PENDING.name(), FraudReviewStatus.ESCALATED.name()));
	}

	// ------------------------------------------------------------------ review actions

	@Override
	@Transactional(rollbackFor = Exception.class)
	public FraudAlertDTO applyReview(Long alertId, FraudReviewAction action, String actorId, String note) {
		String cleanNote = trim(note, MAX_NOTE_LENGTH + 1);
		if (cleanNote == null) {
			throw new BusinessException("NOTE_REQUIRED", "A review note is required for every decision");
		}
		if (cleanNote.length() > MAX_NOTE_LENGTH) {
			throw new BusinessException("NOTE_TOO_LONG",
					"Review note must be at most " + MAX_NOTE_LENGTH + " characters");
		}

		FraudAlert alert = requireAlert(alertId);
		FraudReviewStatus current = parseStatus(alert.getReviewStatus());
		FraudReviewStatus target = action.getTargetStatus();

		if (action == FraudReviewAction.REOPEN) {
			if (current == FraudReviewStatus.PENDING) {
				throw new BusinessException("INVALID_TRANSITION", "Alert is already pending review");
			}
		} else if (current == target) {
			throw new BusinessException("ALREADY_IN_STATE", "Alert is already " + target.name());
		} else if (action == FraudReviewAction.ESCALATE && current.isFinalVerdict()) {
			throw new BusinessException("INVALID_TRANSITION",
					"A decided alert must be reopened before it can be escalated");
		}

		String actor = actorId == null || actorId.isBlank() ? "ADMIN" : actorId.trim();
		LocalDateTime now = LocalDateTime.now();
		alert.setReviewStatus(target.name());
		alert.setReviewedBy(actor);
		// Stamped on every action (including reopen) so devices polling "changed since" see it.
		alert.setReviewedAt(now);
		alert.setReviewNote(cleanNote);
		alertMapper.updateById(alert);

		recordEvent(alert.getId(), actor, action.name(), current.name(), target.name(), cleanNote);
		return toDTO(alert, true);
	}

	// ------------------------------------------------------------------ helpers

	private FraudAlert requireAlert(Long alertId) {
		FraudAlert alert = alertId == null ? null : alertMapper.selectById(alertId);
		if (alert == null) {
			throw new BusinessException("FRAUD_ALERT_NOT_FOUND", "Fraud alert not found: " + alertId);
		}
		return alert;
	}

	private static FraudReviewStatus parseStatus(String status) {
		try {
			return FraudReviewStatus.valueOf(status);
		} catch (RuntimeException e) {
			return FraudReviewStatus.PENDING;
		}
	}

	private static String normalizeFilter(String value) {
		if (value == null || value.isBlank() || "ALL".equalsIgnoreCase(value.trim())) {
			return null;
		}
		return value.trim().toUpperCase(Locale.ROOT);
	}

	private void recordEvent(Long alertId, String actorId, String action, String prev, String next, String note) {
		eventMapper.insert(FraudAlertEvent.builder()
				.alertId(alertId)
				.actorId(actorId)
				.action(action)
				.previousStatus(prev)
				.newStatus(next)
				.note(note)
				.build());
	}

	private String toJson(Object value) {
		try {
			return objectMapper.writeValueAsString(value);
		} catch (JsonProcessingException e) {
			log.warn("Could not serialise fraud alert payload: {}", e.getMessage());
			return "[]";
		}
	}

	private <T> List<T> fromJson(String json, TypeReference<List<T>> type) {
		if (json == null || json.isBlank()) {
			return Collections.emptyList();
		}
		try {
			return objectMapper.readValue(json, type);
		} catch (JsonProcessingException e) {
			log.warn("Could not parse fraud alert payload: {}", e.getMessage());
			return Collections.emptyList();
		}
	}

	public FraudAlertDTO toDTO(FraudAlert alert, boolean includeEvents) {
		List<FraudAlertEventDTO> events = null;
		if (includeEvents) {
			events = eventMapper.selectList(new LambdaQueryWrapper<FraudAlertEvent>()
							.eq(FraudAlertEvent::getAlertId, alert.getId())
							.orderByDesc(FraudAlertEvent::getCreateTime))
					.stream()
					.map(e -> FraudAlertEventDTO.builder()
							.id(e.getId())
							.alertId(e.getAlertId())
							.actorId(e.getActorId())
							.action(e.getAction())
							.previousStatus(e.getPreviousStatus())
							.newStatus(e.getNewStatus())
							.note(e.getNote())
							.createTime(e.getCreateTime())
							.build())
					.toList();
		}
		return FraudAlertDTO.builder()
				.id(alert.getId())
				.userId(alert.getUserId())
				.clientAlertId(alert.getClientAlertId())
				.transactionRef(alert.getTransactionRef())
				.title(alert.getTitle())
				.amount(alert.getAmount())
				.riskLevel(alert.getRiskLevel())
				.riskScore(alert.getRiskScore())
				.signals(fromJson(alert.getSignals(), SIGNAL_LIST))
				.reasons(fromJson(alert.getReasons(), STRING_LIST))
				.detectedAt(alert.getDetectedAt())
				.reviewStatus(alert.getReviewStatus())
				.reviewedBy(alert.getReviewedBy())
				.reviewedAt(alert.getReviewedAt())
				.reviewNote(alert.getReviewNote())
				.createTime(alert.getCreateTime())
				.events(events)
				.build();
	}
}
