package com.peggy.business.conversation.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ConversationDTO {
	private String targetType;
	private Long targetId;
	private Long pocketId;
	private List<CommentDTO> comments;
	private List<ReactionSummaryDTO> reactions;
	private int totalCommentsCount;
}
