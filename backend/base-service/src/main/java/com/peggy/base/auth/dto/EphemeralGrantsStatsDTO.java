package com.peggy.base.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class EphemeralGrantsStatsDTO implements Serializable {

	private long totalCount;
	private long activeCount;
	private long expiringSoonCount; // <= 30 mins
	private long expiredCount;
	private long revokedCount;
	private long capabilityGrantsCount;
	private long roleDelegationsCount;
}
