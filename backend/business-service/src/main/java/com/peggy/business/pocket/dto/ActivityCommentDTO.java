package com.peggy.business.pocket.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ActivityCommentDTO {

	private Long id;
	private Long activityId;
	private Long authorUserId;
	private String authorName;
	private String authorUserCode;
	private String authorAvatarUrl;
	private String content;
	private LocalDateTime createdAt;
}
