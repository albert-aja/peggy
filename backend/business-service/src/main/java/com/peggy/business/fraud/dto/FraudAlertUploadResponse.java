package com.peggy.business.fraud.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Result of a device alert upload. {@code accepted} + {@code duplicates} + {@code rejected} always
 * equals the number of alerts sent. {@code handledClientAlertIds} lists every alert the device can
 * stop retrying: newly stored, already stored, and permanently invalid ones.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudAlertUploadResponse {

	private int accepted;
	private int duplicates;
	private int rejected;
	private List<String> handledClientAlertIds;
}
