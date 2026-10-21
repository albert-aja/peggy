package com.peggy.base.masterdata.dto;

import lombok.Data;

import java.time.LocalDateTime;

@Data
public class PendingPocketIntentDTO {

	private String id;
	private String requestId;
	private String requesterId;
	private String pocketPayload;
	private String status;
	private String createdPocketId;
	private String idempotencyKey;
	private String errorMessage;
	private Integer retryCount;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
