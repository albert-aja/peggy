package com.peggy.base.masterdata.dto;

import com.fasterxml.jackson.databind.JsonNode;
import lombok.Data;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Admin-facing view of one master data revision. Entity id is a string to avoid
 * JavaScript precision loss on 64-bit snowflake ids.
 */
@Data
public class MasterDataRevisionDTO {
	private String id;
	private String entityType;
	private String entityId;
	private Integer revisionNo;
	private String action;
	private JsonNode snapshot;
	private List<String> changedFields;
	private String actorId;
	private String reason;
	private Integer rolledBackFromRevision;
	private LocalDateTime createdAt;
	/** True when this is the newest revision of the entity. */
	private boolean latest;
}
