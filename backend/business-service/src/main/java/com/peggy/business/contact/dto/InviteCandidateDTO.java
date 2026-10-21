package com.peggy.business.contact.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Candidate item returned by the invite-picker API for shared pockets and invitations.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class InviteCandidateDTO {

	private Long userId;
	private String displayName;
	private String userCode;
	private String email;
	private String avatarUrl;
	private Boolean isContact;
	private LocalDateTime lastInteractedAt;
	private Integer interactionCount;
	private Double score;
}
