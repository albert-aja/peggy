package com.peggy.business.infrastructure.cache.admin.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Summary view of a single Redis key for table scanning and visual browsing.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RedisKeySummaryDTO implements Serializable {

	private String key;
	private String type;
	private Long ttlSeconds;
	private Long size;
	private String category;
}
