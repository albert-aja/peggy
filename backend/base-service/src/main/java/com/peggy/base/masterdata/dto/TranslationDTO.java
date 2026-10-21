package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Data transfer object for {@code Translation} entity.
 */
@Data
public class TranslationDTO {

	private Long id;

	@NotBlank
	private String entityType;

	@NotNull
	private Long entityId;

	@NotBlank
	private String field;

	@NotBlank
	private String languageCode;

	@NotBlank
	private String value;
}
