package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Data transfer object for {@code Country} entity.
 */
@Data
public class CountryDTO {

	private Long id;

	@NotBlank
	private String iso2Code;

	private String iso3Code;

	@NotBlank
	private String name;

	private Long currencyId;
}
