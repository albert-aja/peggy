package com.peggy.business.pocketcollab.dto;

import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PocketInvitationDTO {

	private Long id;

	@NotNull(message = "pocketId is required")
	private Long pocketId;

	@NotNull(message = "invitedUserId is required")
	private Long invitedUserId;

	private Long invitedBy;
	private Long roleId;
	private String role;
	private String status;
	private LocalDateTime expiresAt;
	private LocalDateTime respondedAt;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
