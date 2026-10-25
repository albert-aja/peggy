package com.peggy.business.infrastructure.cache.admin.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Detailed view of a single Redis key with deserialized value and pretty JSON representation.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RedisKeyDetailDTO implements Serializable {

	private String key;
	private String type;
	private Long ttlSeconds;
	private Long size;
	private String category;
	private Object value;
	private String valueString;
	private Long expiresAtEpochMs;
}
