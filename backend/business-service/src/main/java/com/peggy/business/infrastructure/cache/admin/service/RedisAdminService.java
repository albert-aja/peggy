package com.peggy.business.infrastructure.cache.admin.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import com.peggy.business.infrastructure.cache.admin.dto.AdminRedisRequests.*;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeyDetailDTO;
import com.peggy.business.infrastructure.cache.admin.dto.RedisKeySummaryDTO;
import com.peggy.business.infrastructure.cache.admin.dto.RedisServerOverviewDTO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.connection.DataType;
import org.springframework.data.redis.connection.RedisConnection;
import org.springframework.data.redis.connection.RedisServerCommands;
import org.springframework.data.redis.core.Cursor;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ScanOptions;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.TimeUnit;

@Slf4j
@Service
@RequiredArgsConstructor
public class RedisAdminService {

	private final RedisTemplate<String, Object> redisTemplate;
	private final ObjectMapper objectMapper = new ObjectMapper()
			.registerModule(new JavaTimeModule())
			.enable(SerializationFeature.INDENT_OUTPUT);

	/**
	 * Categorizes a Redis key name into logical business and platform domains.
	 */
	public static String categorizeKey(String key) {
		if (key == null || key.isBlank()) return "Other";
		if (key.startsWith("CACHE:POCKET:") || key.startsWith("CACHE:USER_POCKETS:")) return "Pockets Cache";
		if (key.startsWith("CACHE:TRANSACTION:")) return "Transactions Cache";
		if (key.startsWith("CACHE:DASHBOARD:")) return "Dashboard Aggregates";
		if (key.startsWith("CACHE:RATES:")) return "Exchange Rates";
		if (key.startsWith("CACHE:COMMODITY:")) return "Commodity Prices";
		if (key.startsWith("RATE_LIMIT:USER:")) return "Rate Limit (User)";
		if (key.startsWith("RATE_LIMIT:IP:")) return "Rate Limit (IP)";
		if (key.startsWith("IDEMPOTENCY:TX:") || key.startsWith("IDEMPOTENCY:LOCK:")) return "Idempotency & Locks";
		if (key.startsWith("BLACKLIST:TOKEN:")) return "Token Blacklist";
		if (key.startsWith("CACHE:")) return "General Cache";
		if (key.startsWith("SESSION:")) return "User Sessions";
		return "Other";
	}

	/**
	 * Inspects server properties, connected clients, memory consumption, and key distribution.
	 */
	public RedisServerOverviewDTO getOverview() {
		RedisServerOverviewDTO.RedisServerOverviewDTOBuilder builder = RedisServerOverviewDTO.builder();

		try {
			Properties info = redisTemplate.execute((RedisCallback<Properties>) RedisServerCommands::info);
			Long dbSize = redisTemplate.execute((RedisCallback<Long>) RedisServerCommands::dbSize);

			builder.connected(true);
			builder.statusMessage("Connected to Redis instance");
			builder.totalKeys(dbSize != null ? dbSize : 0L);

			if (info != null) {
				builder.version(info.getProperty("redis_version", "unknown"));
				builder.redisMode(info.getProperty("redis_mode", "standalone"));
				builder.os(info.getProperty("os", "unknown"));

				builder.uptimeDays(parseLong(info.getProperty("uptime_in_days")));
				builder.uptimeSeconds(parseLong(info.getProperty("uptime_in_seconds")));
				builder.connectedClients(parseLong(info.getProperty("connected_clients")));

				builder.usedMemoryHuman(info.getProperty("used_memory_human", "0B"));
				builder.usedMemoryBytes(parseLong(info.getProperty("used_memory")));
				builder.usedMemoryPeakHuman(info.getProperty("used_memory_peak_human", "0B"));
				builder.usedMemoryPeakBytes(parseLong(info.getProperty("used_memory_peak")));

				builder.memFragmentationRatio(parseDouble(info.getProperty("mem_fragmentation_ratio")));
				builder.totalCommandsProcessed(parseLong(info.getProperty("total_commands_processed")));
				builder.instantaneousOpsPerSec(parseLong(info.getProperty("instantaneous_ops_per_sec")));

				long hits = parseLong(info.getProperty("keyspace_hits"));
				long misses = parseLong(info.getProperty("keyspace_misses"));
				builder.keyspaceHits(hits);
				builder.keyspaceMisses(misses);

				double totalAccess = (double) (hits + misses);
				if (totalAccess > 0) {
					builder.hitRatioPercentage(Math.round((hits / totalAccess) * 1000.0) / 10.0);
				} else {
					builder.hitRatioPercentage(100.0);
				}
			}

			// Gather sample key category distribution via non-blocking scan
			builder.categoryCounts(sampleCategoryCounts(300));

		} catch (Exception e) {
			log.warn("Failed to retrieve Redis server overview: {}", e.getMessage());
			builder.connected(false);
			builder.statusMessage("Redis connection unavailable: " + e.getMessage());
			builder.categoryCounts(Collections.emptyMap());
		}

		return builder.build();
	}

	/**
	 * Scans keys matching pattern without blocking Redis using SCAN cursor.
	 */
	public List<RedisKeySummaryDTO> listKeys(String pattern, String categoryFilter, int limit) {
		int safeLimit = Math.min(Math.max(limit, 1), 1000);
		String searchPattern = (pattern == null || pattern.isBlank()) ? "*" : pattern.trim();
		if (!searchPattern.contains("*") && !searchPattern.contains("?")) {
			searchPattern = "*" + searchPattern + "*";
		}

		List<RedisKeySummaryDTO> result = new ArrayList<>();

		try {
			final String finalSearchPattern = searchPattern;
			Set<String> matchedKeys = redisTemplate.execute((RedisCallback<Set<String>>) connection -> {
				Set<String> keys = new LinkedHashSet<>();
				ScanOptions options = ScanOptions.scanOptions().match(finalSearchPattern).count(200).build();
				try (Cursor<byte[]> cursor = connection.keyCommands().scan(options)) {
					while (cursor.hasNext() && keys.size() < safeLimit * 2) {
						keys.add(new String(cursor.next(), StandardCharsets.UTF_8));
					}
				}
				return keys;
			});

			if (matchedKeys != null) {
				for (String key : matchedKeys) {
					String category = categorizeKey(key);
					if (categoryFilter != null && !categoryFilter.isBlank() && !categoryFilter.equalsIgnoreCase("ALL")) {
						if (!category.equalsIgnoreCase(categoryFilter)) {
							continue;
						}
					}

					DataType dataType = redisTemplate.type(key);
					Long ttl = redisTemplate.getExpire(key, TimeUnit.SECONDS);
					long size = estimateKeySize(key, dataType);

					result.add(RedisKeySummaryDTO.builder()
							.key(key)
							.type(dataType != null ? dataType.code().toLowerCase() : "unknown")
							.ttlSeconds(ttl != null ? ttl : -2L)
							.size(size)
							.category(category)
							.build());

					if (result.size() >= safeLimit) {
						break;
					}
				}
			}
		} catch (Exception e) {
			log.warn("Error scanning Redis keys with pattern '{}': {}", pattern, e.getMessage());
		}

		return result;
	}

	/**
	 * Inspects a specific key, its exact data type, TTL, and formatted value.
	 */
	public RedisKeyDetailDTO getKeyDetail(String key) {
		if (key == null || key.isBlank()) {
			throw new IllegalArgumentException("Key cannot be blank");
		}

		DataType dataType = redisTemplate.type(key);
		if (dataType == null || dataType == DataType.NONE) {
			return RedisKeyDetailDTO.builder()
					.key(key)
					.type("none")
					.ttlSeconds(-2L)
					.size(0L)
					.category(categorizeKey(key))
					.value(null)
					.valueString("(key does not exist or has expired)")
					.build();
		}

		Long ttl = redisTemplate.getExpire(key, TimeUnit.SECONDS);
		long size = estimateKeySize(key, dataType);
		String category = categorizeKey(key);

		Object value = null;
		String valueString = "";

		try {
			switch (dataType) {
				case STRING:
					value = redisTemplate.opsForValue().get(key);
					valueString = formatValueString(value);
					break;
				case HASH:
					Map<Object, Object> entries = redisTemplate.opsForHash().entries(key);
					value = entries;
					valueString = formatValueString(entries);
					break;
				case LIST:
					List<Object> list = redisTemplate.opsForList().range(key, 0, 100);
					value = list;
					valueString = formatValueString(list);
					break;
				case SET:
					Set<Object> set = redisTemplate.opsForSet().members(key);
					value = set;
					valueString = formatValueString(set);
					break;
				case ZSET:
					value = redisTemplate.opsForZSet().rangeWithScores(key, 0, 100);
					valueString = formatValueString(value);
					break;
				default:
					value = redisTemplate.opsForValue().get(key);
					valueString = formatValueString(value);
					break;
			}
		} catch (Exception e) {
			log.warn("Could not deserialize Redis value for key '{}': {}", key, e.getMessage());
			valueString = "(Unable to deserialize object: " + e.getMessage() + ")";
		}

		Long expiresAt = (ttl != null && ttl > 0)
				? System.currentTimeMillis() + (ttl * 1000L)
				: null;

		return RedisKeyDetailDTO.builder()
				.key(key)
				.type(dataType.code().toLowerCase())
				.ttlSeconds(ttl != null ? ttl : -2L)
				.size(size)
				.category(category)
				.value(value)
				.valueString(valueString)
				.expiresAtEpochMs(expiresAt)
				.build();
	}

	/**
	 * Deletes a single key.
	 */
	public boolean deleteKey(String key) {
		if (key == null || key.isBlank()) return false;
		return Boolean.TRUE.equals(redisTemplate.delete(key));
	}

	/**
	 * Deletes a collection of keys in a single batch.
	 */
	public long deleteBatch(List<String> keys) {
		if (keys == null || keys.isEmpty()) return 0L;
		Long deleted = redisTemplate.delete(keys);
		return deleted != null ? deleted : 0L;
	}

	/**
	 * Evicts keys matching a glob pattern using safe non-blocking scan.
	 */
	public long evictPattern(String pattern) {
		if (pattern == null || pattern.isBlank()) return 0L;
		String targetPattern = pattern.trim();
		if (!targetPattern.contains("*")) {
			targetPattern = targetPattern + "*";
		}

		final String finalPattern = targetPattern;
		Set<String> matchedKeys = redisTemplate.execute((RedisCallback<Set<String>>) connection -> {
			Set<String> keys = new HashSet<>();
			ScanOptions options = ScanOptions.scanOptions().match(finalPattern).count(500).build();
			try (Cursor<byte[]> cursor = connection.keyCommands().scan(options)) {
				while (cursor.hasNext()) {
					keys.add(new String(cursor.next(), StandardCharsets.UTF_8));
				}
			}
			return keys;
		});

		if (matchedKeys != null && !matchedKeys.isEmpty()) {
			Long count = redisTemplate.delete(matchedKeys);
			return count != null ? count : 0L;
		}
		return 0L;
	}

	/**
	 * Updates the TTL of a key or persists it permanently (-1).
	 */
	public boolean updateTtl(String key, Long ttlSeconds) {
		if (key == null || key.isBlank() || ttlSeconds == null) return false;
		if (ttlSeconds == -1) {
			return Boolean.TRUE.equals(redisTemplate.persist(key));
		} else if (ttlSeconds == 0) {
			return deleteKey(key);
		} else if (ttlSeconds > 0) {
			return Boolean.TRUE.equals(redisTemplate.expire(key, ttlSeconds, TimeUnit.SECONDS));
		}
		return false;
	}

	/**
	 * Resets rate limit counters for a user, an IP, or clears all rate limit keys.
	 */
	public long resetRateLimit(ResetRateLimitRequest request) {
		if (request == null) return 0L;
		String type = request.getTargetType() != null ? request.getTargetType().toUpperCase() : "ALL";
		String id = request.getIdentifier() != null ? request.getIdentifier().trim() : "";

		if ("USER".equals(type)) {
			if (!id.isBlank() && !"ALL".equalsIgnoreCase(id)) {
				return deleteKey(String.format("RATE_LIMIT:USER:%s", id)) ? 1L : 0L;
			}
			return evictPattern("RATE_LIMIT:USER:*");
		} else if ("IP".equals(type)) {
			if (!id.isBlank() && !"ALL".equalsIgnoreCase(id)) {
				return deleteKey(String.format("RATE_LIMIT:IP:%s", id)) ? 1L : 0L;
			}
			return evictPattern("RATE_LIMIT:IP:*");
		} else {
			return evictPattern("RATE_LIMIT:*");
		}
	}

	/**
	 * Creates or updates a test key for developer verification and visual inspector validation.
	 */
	public void setTestKey(SetTestKeyRequest request) {
		if (request == null || request.getKey() == null || request.getKey().isBlank()) {
			throw new IllegalArgumentException("Key is required");
		}
		long ttl = (request.getTtlSeconds() != null && request.getTtlSeconds() > 0) ? request.getTtlSeconds() : 3600L;
		redisTemplate.opsForValue().set(request.getKey().trim(), request.getValue(), ttl, TimeUnit.SECONDS);
	}

	private Map<String, Long> sampleCategoryCounts(int maxScan) {
		Map<String, Long> counts = new HashMap<>();
		try {
			redisTemplate.execute((RedisCallback<Void>) connection -> {
				ScanOptions options = ScanOptions.scanOptions().match("*").count(100).build();
				try (Cursor<byte[]> cursor = connection.keyCommands().scan(options)) {
					int scanned = 0;
					while (cursor.hasNext() && scanned < maxScan) {
						String key = new String(cursor.next(), StandardCharsets.UTF_8);
						String cat = categorizeKey(key);
						counts.put(cat, counts.getOrDefault(cat, 0L) + 1L);
						scanned++;
					}
				}
				return null;
			});
		} catch (Exception e) {
			log.debug("Sample category counts failed: {}", e.getMessage());
		}
		return counts;
	}

	private long estimateKeySize(String key, DataType type) {
		if (type == null) return 0L;
		try {
			switch (type) {
				case STRING:
					Long strSize = redisTemplate.opsForValue().size(key);
					return strSize != null ? strSize : 0L;
				case HASH:
					Long hashSize = redisTemplate.opsForHash().size(key);
					return hashSize != null ? hashSize : 0L;
				case LIST:
					Long listSize = redisTemplate.opsForList().size(key);
					return listSize != null ? listSize : 0L;
				case SET:
					Long setSize = redisTemplate.opsForSet().size(key);
					return setSize != null ? setSize : 0L;
				case ZSET:
					Long zsetSize = redisTemplate.opsForZSet().size(key);
					return zsetSize != null ? zsetSize : 0L;
				default:
					return 0L;
			}
		} catch (Exception e) {
			return 0L;
		}
	}

	private String formatValueString(Object val) {
		if (val == null) return "";
		if (val instanceof String str) {
			// Check if string contains JSON
			String trimmed = str.trim();
			if ((trimmed.startsWith("{") && trimmed.endsWith("}")) || (trimmed.startsWith("[") && trimmed.endsWith("]"))) {
				try {
					Object parsed = objectMapper.readValue(trimmed, Object.class);
					return objectMapper.writeValueAsString(parsed);
				} catch (Exception e) {
					return str;
				}
			}
			return str;
		}
		try {
			return objectMapper.writeValueAsString(val);
		} catch (Exception e) {
			return String.valueOf(val);
		}
	}

	private long parseLong(String val) {
		if (val == null || val.isBlank()) return 0L;
		try {
			return Long.parseLong(val.trim());
		} catch (NumberFormatException e) {
			return 0L;
		}
	}

	private double parseDouble(String val) {
		if (val == null || val.isBlank()) return 0.0;
		try {
			return Double.parseDouble(val.trim());
		} catch (NumberFormatException e) {
			return 0.0;
		}
	}
}
