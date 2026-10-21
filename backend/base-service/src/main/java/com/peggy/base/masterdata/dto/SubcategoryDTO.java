package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Data transfer object for {@code Subcategory} entity.
 */
@Data
public class SubcategoryDTO {

	private Long id;
	private Long userId;

	@NotBlank
	private String name;

	@NotNull
	private Long categoryId;

	private Boolean isEssential;
}
