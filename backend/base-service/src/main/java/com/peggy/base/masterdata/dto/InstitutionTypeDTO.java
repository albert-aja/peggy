package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code InstitutionType} entity.
 */
@Data
public class InstitutionTypeDTO {

	private Long id;

	@NotBlank
	private String name;

	private Integer itemOrder;
}
