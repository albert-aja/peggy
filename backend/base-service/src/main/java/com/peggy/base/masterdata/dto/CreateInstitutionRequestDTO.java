package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.util.Map;

/**
 * Payload for requesting a new financial institution.
 */
@Data
public class CreateInstitutionRequestDTO {

	@NotBlank(message = "Institution name is required")
	private String name;

	private String type; // 'bank', 'ewallet', 'cash', 'other'
	private String code;
	private String countryCode; // e.g. 'ID'
	private String iconLogo;

	/**
	 * Optional pocket form data if requested inline during pocket creation.
	 */
	private Map<String, Object> pocketPayload;
}
