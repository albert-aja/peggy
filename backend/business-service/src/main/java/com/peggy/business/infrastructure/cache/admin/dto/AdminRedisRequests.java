package com.peggy.business.infrastructure.cache.admin.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

/**
 * Request payload for pattern eviction, batch deletion, TTL update, rate limit reset, and test keys.
 */
public final class AdminRedisRequests {

	private AdminRedisRequests() {
	}

	@Data
	@Builder
	@NoArgsConstructor
	@AllArgsConstructor
	public static class EvictPatternRequest implements Serializable {
		private String pattern;
		private String category;
	}

	@Data
	@Builder
	@NoArgsConstructor
	@AllArgsConstructor
	public static class DeleteBatchRequest implements Serializable {
		private List<String> keys;
	}

	@Data
	@Builder
	@NoArgsConstructor
	@AllArgsConstructor
	public static class UpdateTtlRequest implements Serializable {
		private String key;
		private Long ttlSeconds;
	}

	@Data
	@Builder
	@NoArgsConstructor
	@AllArgsConstructor
	public static class ResetRateLimitRequest implements Serializable {
		/**
		 * Target type: "USER", "IP", or "ALL"
		 */
		private String targetType;
		/**
		 * Target identifier (User ID or IP address). If blank or "ALL", purges all within targetType.
		 */
		private String identifier;
	}

	@Data
	@Builder
	@NoArgsConstructor
	@AllArgsConstructor
	public static class SetTestKeyRequest implements Serializable {
		private String key;
		private String value;
		private Long ttlSeconds;
	}
}
