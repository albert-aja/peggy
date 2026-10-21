package com.peggy.base.masterdata.dto;

import lombok.Data;

/**
 * Plausible matching merchant candidate for deduplication and reviewer assistance.
 */
@Data
public class MerchantDuplicateCandidateDTO {

	private Long id;
	private String name;
	private String normalizedName;
	private String matchType; // 'EXACT', 'ALIAS', 'FUZZY'
	private Double similarityScore; // 0.0 - 1.0
	private Boolean isVerified;
	private Long countryId;
	private String iconLogo;
}
