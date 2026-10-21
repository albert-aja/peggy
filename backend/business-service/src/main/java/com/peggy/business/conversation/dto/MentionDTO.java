package com.peggy.business.conversation.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class MentionDTO {
	private Long userId;
	private String username;
	private Integer startIndex;
	private Integer endIndex;
}
