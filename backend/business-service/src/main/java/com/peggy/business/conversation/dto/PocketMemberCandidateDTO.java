package com.peggy.business.conversation.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PocketMemberCandidateDTO {
	private Long userId;
	private String name;
	private String userCode;
	private String email;
	private String avatarUrl;
	private String role;
	private boolean isOwner;
}
