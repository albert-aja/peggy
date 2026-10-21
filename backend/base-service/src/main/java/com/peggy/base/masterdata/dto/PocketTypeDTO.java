package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code PocketType} entity.
 */
@Data
public class PocketTypeDTO {

	private Long id;

	@NotBlank
	private String code;

	private Integer itemOrder;
}
