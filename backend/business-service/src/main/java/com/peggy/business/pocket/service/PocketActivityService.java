package com.peggy.business.pocket.service;

import com.peggy.business.pocket.dto.ActivityCommentDTO;
import com.peggy.business.pocket.dto.ActivityReactionDTO;
import com.peggy.business.pocket.dto.PocketActivityDTO;

import java.util.List;
import java.util.Map;

public interface PocketActivityService {

	List<PocketActivityDTO> listActivities(Long pocketId, Long currentUserId, int page, int size);

	PocketActivityDTO postMessage(Long pocketId, Long userId, String content);

	ActivityCommentDTO addComment(Long activityId, Long userId, String content);

	ActivityReactionDTO toggleReaction(Long activityId, Long userId, String reactionType);

	PocketActivityDTO logEvent(Long pocketId, Long actorUserId, String eventType, String entityType, Long entityId, String content, Map<String, Object> metadata);
}
