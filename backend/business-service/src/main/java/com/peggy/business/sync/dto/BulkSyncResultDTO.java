package com.peggy.business.sync.dto;

import com.peggy.business.transaction.dto.TransactionDTO;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Result of an individual operation inside the bulk batch ingestion payload.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BulkSyncResultDTO {

	private String operationId;
	private String clientId;
	private String entityType;
	private Long serverTransactionId;
	private String status; // SYNCED, CONFLICT, FAILED, DUPLICATE
	private Integer serverVersion;
	private String message;
	private TransactionDTO currentServerData;
	private String conflictReason;
	private List<String> conflictingFields;
	private List<String> allowedResolutions;
}
