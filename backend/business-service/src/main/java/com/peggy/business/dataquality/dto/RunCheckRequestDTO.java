package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RunCheckRequestDTO {

	private String checkCode; // TRANSACTION_QUALITY, BALANCE_RECONCILIATION, SNAPSHOT_INTEGRITY, BACKGROUND_JOB_HEALTH, EXTERNAL_DATA_FRESHNESS, OFFLINE_SYNC_HEALTH, ALL
	private String scopeType; // USER, POCKET, SYSTEM
	private Long scopeId;
}
