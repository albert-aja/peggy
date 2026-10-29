package com.peggy.base.auth.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RevokeEphemeralGrantRequest implements Serializable {

	@NotBlank(message = "revocationReason is required")
	private String revocationReason;

	private String revokedBy;
}
