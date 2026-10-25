package com.peggy.business.infrastructure.cache.admin.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.Map;

/**
 * High-level Redis server statistics, health status, and key breakdown.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RedisServerOverviewDTO implements Serializable {

	private boolean connected;
	private String statusMessage;
	private String version;
	private String redisMode;
	private String os;
	private Long uptimeDays;
	private Long uptimeSeconds;
	private Long connectedClients;
	private String usedMemoryHuman;
	private Long usedMemoryBytes;
	private String usedMemoryPeakHuman;
	private Long usedMemoryPeakBytes;
	private Double memFragmentationRatio;
	private Long totalKeys;
	private Long totalCommandsProcessed;
	private Long instantaneousOpsPerSec;
	private Long keyspaceHits;
	private Long keyspaceMisses;
	private Double hitRatioPercentage;
	private Map<String, Long> categoryCounts;
}
