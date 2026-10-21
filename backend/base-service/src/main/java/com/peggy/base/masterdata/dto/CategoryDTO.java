package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code Category} entity.
 */
@Data
public class CategoryDTO {

	private Long id;

	@NotBlank
	private String name;

	@NotBlank
	private String type;

	private String svgPath;
	private Integer sortOrder;
}
