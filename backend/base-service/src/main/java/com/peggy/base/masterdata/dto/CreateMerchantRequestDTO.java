package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Payload for requesting a new merchant master data.
 */
@Data
public class CreateMerchantRequestDTO {

	@NotBlank(message = "Merchant name is required")
	private String name;

	private Long categoryId;
	private Long subcategoryId;
	private String countryCode; // e.g. 'ID'
	private String scope;       // 'LOCAL' or 'GLB'
	private String iconLogo;
}
