package com.peggy.business.infrastructure.cache.admin.controller;

import com.peggy.business.infrastructure.cache.admin.dto.AdminRedisRequests.*;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeyDetailDTO;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeySummaryDTO;
import com.peggy.business.infrastructure.cache.admin.dto.RedisServerOverviewDTO;
import com.peggy.business.infrastructure.cache.admin.service.RedisAdminService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Administrative controller for Redis cache & key visual inspector.
 * Provides real-time metrics, non-blocking key browser, TTL countdowns,
 * key content viewer, and manual cache eviction / rate limit resets.
 */
@Slf4j
@RestController
@RequestMapping({"/api/v1/admin/redis", "/api/admin/redis"})
@RequiredArgsConstructor
public class AdminRedisController {

	private final RedisAdminService redisAdminService;

	/**
	 * Redis instance overview, telemetry, memory metrics and category breakdown.
	 */
	@GetMapping("/overview")
	public BaseResponse<RedisServerOverviewDTO> getOverview() {
		return BaseResponse.ok(redisAdminService.getOverview());
	}

	/**
	 * Search and list keys matching pattern or filtered by category.
	 */
	@GetMapping("/keys")
	public BaseResponse<List<RedisKeySummaryDTO>> listKeys(
			@RequestParam(defaultValue = "*") String pattern,
			@RequestParam(required = false) String category,
			@RequestParam(defaultValue = "150") int limit) {
		return BaseResponse.ok(redisAdminService.listKeys(pattern, category, limit));
	}

	/**
	 * Direct visual inspector for a single Redis key with deserialized value.
	 */
	@GetMapping("/key")
	public BaseResponse<RedisKeyDetailDTO> getKeyDetail(@RequestParam String key) {
		if (key == null || key.isBlank()) {
			return BaseResponse.error("Key parameter is required");
		}
		return BaseResponse.ok(redisAdminService.getKeyDetail(key));
	}

	/**
	 * Delete a single key.
	 */
	@DeleteMapping("/key")
	public BaseResponse<Map<String, Object>> deleteKey(@RequestParam String key) {
		if (key == null || key.isBlank()) {
			return BaseResponse.error("Key parameter is required");
		}
		boolean deleted = redisAdminService.deleteKey(key);
		return BaseResponse.ok(Map.of(
				"key", key,
				"deleted", deleted,
				"message", deleted ? "Key successfully evicted" : "Key was not found or already expired"
		));
	}

	/**
	 * Delete multiple selected keys in a batch.
	 */
	@PostMapping("/keys/delete-batch")
	public BaseResponse<Map<String, Object>> deleteBatch(@RequestBody DeleteBatchRequest request) {
		if (request == null || request.getKeys() == null || request.getKeys().isEmpty()) {
			return BaseResponse.error("No keys provided for batch deletion");
		}
		long count = redisAdminService.deleteBatch(request.getKeys());
		return BaseResponse.ok(Map.of(
				"deletedCount", count,
				"requestedCount", request.getKeys().size(),
				"message", String.format("Successfully evicted %d key(s)", count)
		));
	}

	/**
	 * Evict all keys matching glob pattern (e.g. CACHE:*, IDEMPOTENCY:*).
	 */
	@PostMapping("/keys/evict-pattern")
	public BaseResponse<Map<String, Object>> evictPattern(@RequestBody EvictPatternRequest request) {
		if (request == null || ((request.getPattern() == null || request.getPattern().isBlank()) && (request.getCategory() == null || request.getCategory().isBlank()))) {
			return BaseResponse.error("Eviction pattern or category is required");
		}

		String pattern = request.getPattern();
		if (pattern == null || pattern.isBlank()) {
			// Predefined category patterns
			pattern = switch (request.getCategory()) {
				case "Pockets Cache" -> "CACHE:*POCKET*";
				case "Transactions Cache" -> "CACHE:TRANSACTION:*";
				case "Dashboard Aggregates" -> "CACHE:DASHBOARD:*";
				case "Exchange Rates" -> "CACHE:RATES:*";
				case "Commodity Prices" -> "CACHE:COMMODITY:*";
				case "Rate Limit (User)" -> "RATE_LIMIT:USER:*";
				case "Rate Limit (IP)" -> "RATE_LIMIT:IP:*";
				case "Idempotency & Locks" -> "IDEMPOTENCY:*";
				case "Token Blacklist" -> "BLACKLIST:TOKEN:*";
				default -> "CACHE:*";
			};
		}

		long count = redisAdminService.evictPattern(pattern);
		return BaseResponse.ok(Map.of(
				"pattern", pattern,
				"evictedCount", count,
				"message", String.format("Evicted %d key(s) matching '%s'", count, pattern)
		));
	}

	/**
	 * Update key TTL or persist it (-1).
	 */
	@PostMapping("/ttl")
	public BaseResponse<Map<String, Object>> updateTtl(@RequestBody UpdateTtlRequest request) {
		if (request == null || request.getKey() == null || request.getTtlSeconds() == null) {
			return BaseResponse.error("Key and ttlSeconds are required");
		}
		boolean updated = redisAdminService.updateTtl(request.getKey(), request.getTtlSeconds());
		return BaseResponse.ok(Map.of(
				"key", request.getKey(),
				"ttlSeconds", request.getTtlSeconds(),
				"updated", updated,
				"message", updated ? "TTL successfully updated" : "Failed to update TTL (key may have expired)"
		));
	}

	/**
	 * Reset rate limit counters for a user, an IP, or purge all rate limit buckets.
	 */
	@PostMapping("/rate-limit/reset")
	public BaseResponse<Map<String, Object>> resetRateLimit(@RequestBody ResetRateLimitRequest request) {
		long count = redisAdminService.resetRateLimit(request);
		String type = (request != null && request.getTargetType() != null) ? request.getTargetType() : "ALL";
		String id = (request != null && request.getIdentifier() != null) ? request.getIdentifier() : "";
		return BaseResponse.ok(Map.of(
				"targetType", type,
				"identifier", id,
				"resetCount", count,
				"message", String.format("Reset %d rate limit record(s)", count)
		));
	}

	/**
	 * Set a test key for visual inspector validation and developer verification.
	 */
	@PostMapping("/test-key")
	public BaseResponse<Map<String, Object>> setTestKey(@RequestBody SetTestKeyRequest request) {
		if (request == null || request.getKey() == null || request.getKey().isBlank()) {
			return BaseResponse.error("Key name is required");
		}
		redisAdminService.setTestKey(request);
		return BaseResponse.ok(Map.of(
				"key", request.getKey(),
				"value", request.getValue() != null ? request.getValue() : "",
				"ttlSeconds", request.getTtlSeconds() != null ? request.getTtlSeconds() : 3600L,
				"message", "Test key successfully created in Redis"
		));
	}
}
