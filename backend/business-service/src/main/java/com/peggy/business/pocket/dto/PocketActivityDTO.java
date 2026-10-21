package com.peggy.business.pocket.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PocketActivityDTO {

	private Long id;
	private Long pocketId;
	private Long actorUserId;
	private String actorName;
	private String actorUserCode;
	private String actorAvatarUrl;
	private String eventType;
	private String content;
	private String entityType;
	private Long entityId;
	private Map<String, Object> metadata;

	@Builder.Default
	private List<ActivityCommentDTO> comments = new ArrayList<>();

	@Builder.Default
	private List<ActivityReactionDTO> reactions = new ArrayList<>();

	private LocalDateTime createdAt;
}
