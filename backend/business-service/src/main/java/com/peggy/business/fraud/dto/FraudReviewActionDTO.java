package com.peggy.business.fraud.dto;

import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Body of an admin review action. A note is mandatory so every verdict leaves an audit rationale.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudReviewActionDTO {

	@Size(max = 500)
	private String note;
}
