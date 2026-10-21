package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code Institution} entity.
 */
@Data
public class InstitutionDTO {

	private Long id;

	@NotBlank
	private String name;

	@NotBlank
	private String code;

	private String type;
	private Integer itemOrder;
	private String iconLogo;
}
