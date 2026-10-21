package com.peggy.base.masterdata.dto;

import lombok.Data;

@Data
public class AdminReviewRequestDTO {

	/**
	 * Review action: 'APPROVE', 'REJECT', or 'ADD_ALIAS'.
	 */
	private String action;

	private String reviewNotes;
	private String rejectionReason;

	/**
	 * Target merchant ID if adding requested name as an alias.
	 */
	private Long existingMerchantId;
}
