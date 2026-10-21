package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code Merchant} entity.
 */
@Data
public class MerchantDTO {

	private Long id;
	private Long userId;

	@NotBlank
	private String name;

	@NotBlank
	private String normalizedName;

	private String iconLogo;
	private Long categoryId;
	private Long subcategoryId;
	private Boolean isVerified;
	private Integer popularityScore;
	private Long countryId;
}
