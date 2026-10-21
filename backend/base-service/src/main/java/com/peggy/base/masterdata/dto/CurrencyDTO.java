package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Data transfer object for {@code Currency} entity.
 */
@Data
public class CurrencyDTO {

	private Long id;

	@NotBlank
	private String name;

	@NotBlank
	private String code;

	@NotBlank
	private String symbol;

	@NotNull
	private Integer decimalPlaces;
}
