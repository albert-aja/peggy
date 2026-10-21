package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code MerchantTag} entity.
 */
@Data
public class MerchantTagDTO {

	private Long id;

	@NotBlank
	private String tag;
}
