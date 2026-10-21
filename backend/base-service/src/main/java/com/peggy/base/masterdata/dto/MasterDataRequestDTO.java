package com.peggy.base.masterdata.dto;

import lombok.Data;

import java.time.LocalDateTime;

@Data
public class MasterDataRequestDTO {

	private String id;
	private String ticketCode;
	private String category;
	private String scope;
	private String countryCode;
	private Long countryId;
	private String requestedName;
	private String normalizedName;
	private String status;
	private String requesterId;
	private String reviewerId;
	private String reviewNotes;
	private String rejectionReason;
	private Long possibleDuplicateId;
	private String resultEntityType;
	private String resultEntityId;
	private String payload;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
