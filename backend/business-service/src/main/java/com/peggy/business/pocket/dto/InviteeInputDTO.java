package com.peggy.business.pocket.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Invitee input when creating a shared pocket with initial invitees.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class InviteeInputDTO {

	@NotNull(message = "userId is required")
	@JsonProperty("user_id")
	private Long userId;

	private String role;

	@JsonProperty("role_id")
	private Long roleId;

	public void setUserId(Long userId) {
		this.userId = userId;
	}

	public void setRoleId(Long roleId) {
		this.roleId = roleId;
	}
}
