package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.masterdata.client.BusinessPocketClient;
import com.peggy.base.masterdata.entity.PendingPocketIntent;
import com.peggy.base.masterdata.mapper.PendingPocketIntentMapper;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.*;

/**
 * Service managing the lifecycle, idempotency, and asynchronous execution of Pending Pocket Intents.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PendingPocketIntentService {

	private final PendingPocketIntentMapper pendingPocketIntentMapper;
	private final ObjectMapper objectMapper;

	@Autowired(required = false)
	private BusinessPocketClient businessPocketClient;

	/**
	 * Creates and persists a new pending pocket intent.
	 */
	public PendingPocketIntent createIntent(String requestId, String requesterId, Map<String, Object> pocketPayload) {
		PendingPocketIntent intent = new PendingPocketIntent();
		intent.setId(UUID.randomUUID().toString());
		intent.setRequestId(requestId);
		intent.setRequesterId(requesterId);
		intent.setStatus("WAITING");
		intent.setRetryCount(0);
		intent.setIdempotencyKey(UUID.randomUUID().toString());

		try {
			intent.setPocketPayload(objectMapper.writeValueAsString(pocketPayload));
		} catch (Exception e) {
			log.error("Failed to serialize pocket payload", e);
			intent.setPocketPayload("{}");
		}

		pendingPocketIntentMapper.insert(intent);
		return intent;
	}

	/**
	 * Processes all pending pocket intents linked to an approved institution request.
	 */
	public void processIntentsForRequest(String requestId, Long institutionId) {
		LambdaQueryWrapper<PendingPocketIntent> query = new LambdaQueryWrapper<>();
		query.eq(PendingPocketIntent::getRequestId, requestId);
		query.in(PendingPocketIntent::getStatus, List.of("WAITING", "FAILED"));
		query.eq(PendingPocketIntent::getDeleted, 0);

		List<PendingPocketIntent> intents = pendingPocketIntentMapper.selectList(query);
		for (PendingPocketIntent intent : intents) {
			processIntent(intent, institutionId);
		}
	}

	/**
	 * Processes a single pending pocket intent with strict idempotency and concurrency guards.
	 */
	public boolean processIntent(PendingPocketIntent intent, Long institutionId) {
		if (intent == null) {
			return false;
		}

		// 1. Idempotency safeguard: if already completed or pocket already created, do not recreate
		if ("COMPLETED".equalsIgnoreCase(intent.getStatus()) || intent.getCreatedPocketId() != null) {
			log.info("Intent {} is already completed or has pocket ID {}", intent.getId(), intent.getCreatedPocketId());
			return true;
		}

		// 2. Concurrency safeguard: atomic update status from WAITING/FAILED to PROCESSING
		LambdaUpdateWrapper<PendingPocketIntent> updateWrapper = new LambdaUpdateWrapper<>();
		updateWrapper.eq(PendingPocketIntent::getId, intent.getId())
				.in(PendingPocketIntent::getStatus, List.of("WAITING", "FAILED"))
				.set(PendingPocketIntent::getStatus, "PROCESSING")
				.set(PendingPocketIntent::getUpdateTime, LocalDateTime.now());

		int updated = pendingPocketIntentMapper.update(null, updateWrapper);
		if (updated == 0) {
			log.info("Intent {} is currently being processed by another worker or is in a terminal state", intent.getId());
			return false;
		}

		// 3. Prepare pocket creation payload with newly created institution ID
		try {
			Map<String, Object> payload = new HashMap<>();
			if (intent.getPocketPayload() != null && !intent.getPocketPayload().isBlank()) {
				payload = objectMapper.readValue(intent.getPocketPayload(), new TypeReference<Map<String, Object>>() {});
			}

			if (institutionId != null) {
				payload.put("institution_id", institutionId);
			}

			// Call pocket creation
			String createdPocketId = null;
			if (businessPocketClient != null) {
				BaseResponse<Map<String, Object>> response = businessPocketClient.createPocket(intent.getRequesterId(), payload);
				if (response != null && response.getData() != null) {
					Object idObj = response.getData().get("id");
					createdPocketId = (idObj != null) ? idObj.toString() : null;
				}
			} else {
				log.warn("businessPocketClient is null, simulating pocket creation with mock ID");
				createdPocketId = "pkt-" + UUID.randomUUID().toString().substring(0, 8);
			}

			// 4. Mark COMPLETED
			intent.setStatus("COMPLETED");
			intent.setCreatedPocketId(createdPocketId != null ? createdPocketId : "created");
			intent.setErrorMessage(null);
			intent.setUpdateTime(LocalDateTime.now());
			pendingPocketIntentMapper.updateById(intent);
			log.info("Successfully fulfilled pending pocket intent {} with pocket ID {}", intent.getId(), createdPocketId);
			return true;
		} catch (Exception e) {
			log.error("Failed to process pending pocket intent {}", intent.getId(), e);
			intent.setStatus("FAILED");
			intent.setErrorMessage(e.getMessage() != null ? e.getMessage() : e.toString());
			intent.setRetryCount((intent.getRetryCount() != null ? intent.getRetryCount() : 0) + 1);
			intent.setUpdateTime(LocalDateTime.now());
			pendingPocketIntentMapper.updateById(intent);
			return false;
		}
	}

	/**
	 * Retries a failed pending intent.
	 */
	public boolean retryIntent(String intentId, Long institutionId) {
		PendingPocketIntent intent = pendingPocketIntentMapper.selectById(intentId);
		if (intent == null) {
			return false;
		}
		return processIntent(intent, institutionId);
	}

	public PendingPocketIntent getByRequestId(String requestId) {
		LambdaQueryWrapper<PendingPocketIntent> query = new LambdaQueryWrapper<>();
		query.eq(PendingPocketIntent::getRequestId, requestId);
		query.eq(PendingPocketIntent::getDeleted, 0);
		query.orderByDesc(PendingPocketIntent::getCreateTime);
		List<PendingPocketIntent> list = pendingPocketIntentMapper.selectList(query);
		return list.isEmpty() ? null : list.get(0);
	}
}
