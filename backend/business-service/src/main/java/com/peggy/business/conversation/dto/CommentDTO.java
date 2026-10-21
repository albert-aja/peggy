package com.peggy.business.conversation.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CommentDTO {
	private Long id;
	private String targetType;
	private Long targetId;
	private Long pocketId;
	private Long parentId;
	private Long authorUserId;
	private String authorName;
	private String authorUserCode;
	private String authorAvatarUrl;
	private String content;
	private boolean deleted;
	private LocalDateTime createdAt;
	private List<ReactionSummaryDTO> reactions;
	private List<MentionDTO> mentions;
	private List<CommentDTO> replies;
	private int repliesCount;
}
