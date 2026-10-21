package com.peggy.business.pocket.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.Activity;
import com.peggy.business.contact.entity.Comment;
import com.peggy.business.contact.entity.Reaction;
import com.peggy.business.contact.mapper.ActivityMapper;
import com.peggy.business.contact.mapper.CommentMapper;
import com.peggy.business.contact.mapper.ReactionMapper;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.pocket.dto.ActivityCommentDTO;
import com.peggy.business.pocket.dto.ActivityReactionDTO;
import com.peggy.business.pocket.dto.PocketActivityDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.service.PocketActivityService;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class PocketActivityServiceImpl implements PocketActivityService {

	private final ActivityMapper activityMapper;
	private final CommentMapper commentMapper;
	private final ReactionMapper reactionMapper;
	private final PocketMapper pocketMapper;
	private final PocketUserMapper pocketUserMapper;
	private final NotificationService notificationService;
	private final RecentInteractionService recentInteractionService;
	private final ObjectMapper objectMapper;
	private final com.peggy.business.pocket.stream.PocketStreamManager pocketStreamManager;

	@Lazy
	private final UserClient userClient;

	@Override
	public List<PocketActivityDTO> listActivities(Long pocketId, Long currentUserId, int page, int size) {
		if (pocketId == null) {
			return Collections.emptyList();
		}

		Page<Activity> activityPage = new Page<>(Math.max(1, page), Math.max(1, Math.min(size, 50)));
		LambdaQueryWrapper<Activity> qw = new LambdaQueryWrapper<Activity>()
				.eq(Activity::getPocketId, pocketId)
				.orderByDesc(Activity::getCreatedAt);

		List<Activity> activities = activityMapper.selectPage(activityPage, qw).getRecords();
		if (activities.isEmpty()) {
			return Collections.emptyList();
		}

		List<Long> activityIds = activities.stream().map(Activity::getId).toList();

		// Fetch all comments for these activities
		List<Comment> allComments = commentMapper.selectList(
				new LambdaQueryWrapper<Comment>()
						.in(Comment::getActivityId, activityIds)
						.orderByAsc(Comment::getCreatedAt)
		);
		Map<Long, List<Comment>> commentsByActivity = allComments.stream()
				.collect(Collectors.groupingBy(Comment::getActivityId));

		// Fetch all reactions for these activities
		List<Reaction> allReactions = reactionMapper.selectList(
				new LambdaQueryWrapper<Reaction>()
						.in(Reaction::getActivityId, activityIds)
		);
		Map<Long, List<Reaction>> reactionsByActivity = allReactions.stream()
				.collect(Collectors.groupingBy(Reaction::getActivityId));

		// Collect user IDs for profile resolution
		Set<Long> userIds = new HashSet<>();
		activities.forEach(a -> userIds.add(a.getActorUserId()));
		allComments.forEach(c -> userIds.add(c.getAuthorUserId()));
		Map<Long, UserInfo> userProfiles = resolveUserProfiles(userIds);

		List<PocketActivityDTO> result = new ArrayList<>();
		for (Activity a : activities) {
			UserInfo actor = userProfiles.getOrDefault(a.getActorUserId(), new UserInfo("User " + a.getActorUserId(), "US-" + a.getActorUserId(), null));

			// Parse metadata
			Map<String, Object> meta = parseMetadata(a.getMetadata());
			String content = meta != null && meta.containsKey("message") ? String.valueOf(meta.get("message")) : "";

			// Build comment DTOs
			List<Comment> cList = commentsByActivity.getOrDefault(a.getId(), Collections.emptyList());
			List<ActivityCommentDTO> commentDTOs = cList.stream().map(c -> {
				UserInfo author = userProfiles.getOrDefault(c.getAuthorUserId(), new UserInfo("User " + c.getAuthorUserId(), "US-" + c.getAuthorUserId(), null));
				return ActivityCommentDTO.builder()
						.id(c.getId())
						.activityId(c.getActivityId())
						.authorUserId(c.getAuthorUserId())
						.authorName(author.name)
						.authorUserCode(author.code)
						.authorAvatarUrl(author.avatar)
						.content(c.getContent())
						.createdAt(c.getCreatedAt())
						.build();
			}).collect(Collectors.toList());

			// Build reaction DTOs
			List<Reaction> rList = reactionsByActivity.getOrDefault(a.getId(), Collections.emptyList());
			Map<String, Long> reactionCounts = rList.stream()
					.collect(Collectors.groupingBy(Reaction::getReactionType, Collectors.counting()));

			Set<String> currentUserReactedTypes = rList.stream()
					.filter(r -> Objects.equals(r.getUserId(), currentUserId))
					.map(Reaction::getReactionType)
					.collect(Collectors.toSet());

			List<ActivityReactionDTO> reactionDTOs = reactionCounts.entrySet().stream()
					.map(entry -> ActivityReactionDTO.builder()
							.reactionType(entry.getKey())
							.count(entry.getValue().intValue())
							.userReacted(currentUserReactedTypes.contains(entry.getKey()))
							.build())
					.collect(Collectors.toList());

			result.add(PocketActivityDTO.builder()
					.id(a.getId())
					.pocketId(a.getPocketId())
					.actorUserId(a.getActorUserId())
					.actorName(actor.name)
					.actorUserCode(actor.code)
					.actorAvatarUrl(actor.avatar)
					.eventType(a.getEventType())
					.content(content)
					.entityType(a.getEntityType())
					.entityId(a.getEntityId())
					.metadata(meta)
					.comments(commentDTOs)
					.reactions(reactionDTOs)
					.createdAt(a.getCreatedAt())
					.build());
		}

		return result;
	}

	@Override
	@Transactional
	public PocketActivityDTO postMessage(Long pocketId, Long userId, String content) {
		Pocket pocket = pocketMapper.selectById(pocketId);
		if (pocket == null) {
			throw new BusinessException("NOT_FOUND", "Pocket not found");
		}

		Map<String, Object> meta = new HashMap<>();
		meta.put("message", content);
		String metaJson = writeMetadata(meta);

		Activity activity = new Activity();
		activity.setPocketId(pocketId);
		activity.setActorUserId(userId);
		activity.setEventType("CHAT_MESSAGE");
		activity.setEntityType("POCKET");
		activity.setEntityId(pocketId);
		activity.setMetadata(metaJson);
		activity.setCreatedAt(LocalDateTime.now());
		activityMapper.insert(activity);

		// Find other members in this pocket
		List<Long> otherMemberIds = getOtherPocketMemberIds(pocketId, pocket.getUserId(), userId);

		if (!otherMemberIds.isEmpty()) {
			// Send notification respecting pocket mute_chat
			try {
				notificationService.dispatch(NotificationEvent.builder()
						.notificationType("POCKET_CHAT_MESSAGE")
						.category("CHAT")
						.priority("NORMAL")
						.actorType("USER")
						.actorId(userId)
						.referenceType("POCKET")
						.referenceId(pocketId)
						.recipientUserIds(otherMemberIds)
						.defaultTitle("New Message in " + pocket.getName())
						.defaultBody(content)
						.build());
			} catch (Exception e) {
				log.warn("Failed to dispatch chat notification: {}", e.getMessage());
			}

			// Record recent interactions with members
			for (Long otherId : otherMemberIds) {
				try {
					recentInteractionService.recordInteraction(userId, otherId, InteractionEventType.SHARED_POCKET_ACTIVITY);
				} catch (Exception ignored) {
				}
			}
		}

		Map<Long, UserInfo> profiles = resolveUserProfiles(Collections.singleton(userId));
		UserInfo author = profiles.getOrDefault(userId, new UserInfo("User " + userId, "US-" + userId, null));

		PocketActivityDTO dto = PocketActivityDTO.builder()
				.id(activity.getId())
				.pocketId(pocketId)
				.actorUserId(userId)
				.actorName(author.name)
				.actorUserCode(author.code)
				.actorAvatarUrl(author.avatar)
				.eventType("CHAT_MESSAGE")
				.content(content)
				.entityType("POCKET")
				.entityId(pocketId)
				.metadata(meta)
				.comments(new ArrayList<>())
				.reactions(new ArrayList<>())
				.createdAt(activity.getCreatedAt())
				.build();

		if (pocketStreamManager != null) {
			try {
				pocketStreamManager.broadcastActivity(pocketId, dto);
			} catch (Exception e) {
				log.debug("Stream broadcast failed: {}", e.getMessage());
			}
		}

		return dto;
	}

	@Override
	@Transactional
	public ActivityCommentDTO addComment(Long activityId, Long userId, String content) {
		Activity activity = activityMapper.selectById(activityId);
		if (activity == null) {
			throw new BusinessException("NOT_FOUND", "Activity not found");
		}

		Comment comment = new Comment();
		comment.setActivityId(activityId);
		comment.setAuthorUserId(userId);
		comment.setContent(content);
		comment.setCreatedAt(LocalDateTime.now());
		commentMapper.insert(comment);

		// Notify activity author if not self
		if (!Objects.equals(activity.getActorUserId(), userId)) {
			try {
				notificationService.dispatch(NotificationEvent.builder()
						.notificationType("POCKET_ACTIVITY_COMMENT")
						.category("CHAT")
						.priority("NORMAL")
						.actorType("USER")
						.actorId(userId)
						.referenceType("POCKET")
						.referenceId(activity.getPocketId())
						.recipientUserIds(Collections.singletonList(activity.getActorUserId()))
						.defaultTitle("New comment on your activity")
						.defaultBody(content)
						.build());
			} catch (Exception e) {
				log.warn("Failed to dispatch comment notification: {}", e.getMessage());
			}
		}

		Map<Long, UserInfo> profiles = resolveUserProfiles(Collections.singleton(userId));
		UserInfo author = profiles.getOrDefault(userId, new UserInfo("User " + userId, "US-" + userId, null));

		ActivityCommentDTO commentDTO = ActivityCommentDTO.builder()
				.id(comment.getId())
				.activityId(activityId)
				.authorUserId(userId)
				.authorName(author.name)
				.authorUserCode(author.code)
				.authorAvatarUrl(author.avatar)
				.content(content)
				.createdAt(comment.getCreatedAt())
				.build();

		if (pocketStreamManager != null) {
			try {
				pocketStreamManager.broadcastComment(activity.getPocketId(), activityId, commentDTO);
			} catch (Exception e) {
				log.debug("Stream broadcast comment failed: {}", e.getMessage());
			}
		}

		return commentDTO;
	}

	@Override
	@Transactional
	public ActivityReactionDTO toggleReaction(Long activityId, Long userId, String reactionType) {
		Activity activity = activityMapper.selectById(activityId);
		if (activity == null) {
			throw new BusinessException("NOT_FOUND", "Activity not found");
		}

		String safeType = reactionType != null ? reactionType.trim().toUpperCase() : "LIKE";

		LambdaQueryWrapper<Reaction> qw = new LambdaQueryWrapper<Reaction>()
				.eq(Reaction::getActivityId, activityId)
				.eq(Reaction::getUserId, userId);

		Reaction existing = reactionMapper.selectOne(qw);
		boolean userReacted;

		if (existing != null) {
			if (safeType.equals(existing.getReactionType())) {
				// Toggle off
				reactionMapper.deleteById(existing.getId());
				userReacted = false;
			} else {
				// Switch reaction type
				existing.setReactionType(safeType);
				reactionMapper.updateById(existing);
				userReacted = true;
			}
		} else {
			// Add new reaction
			Reaction r = new Reaction();
			r.setActivityId(activityId);
			r.setUserId(userId);
			r.setReactionType(safeType);
			r.setCreatedAt(LocalDateTime.now());
			reactionMapper.insert(r);
			userReacted = true;
		}

		// Count total of this reaction type
		Long count = reactionMapper.selectCount(new LambdaQueryWrapper<Reaction>()
				.eq(Reaction::getActivityId, activityId)
				.eq(Reaction::getReactionType, safeType));

		ActivityReactionDTO reactionDTO = ActivityReactionDTO.builder()
				.reactionType(safeType)
				.count(count != null ? count.intValue() : 0)
				.userReacted(userReacted)
				.build();

		if (pocketStreamManager != null) {
			try {
				pocketStreamManager.broadcastReaction(activity.getPocketId(), activityId, reactionDTO);
			} catch (Exception e) {
				log.debug("Stream broadcast reaction failed: {}", e.getMessage());
			}
		}

		return reactionDTO;
	}

	@Override
	@Transactional
	public PocketActivityDTO logEvent(Long pocketId, Long actorUserId, String eventType, String entityType, Long entityId, String content, Map<String, Object> metadata) {
		Map<String, Object> meta = metadata != null ? new HashMap<>(metadata) : new HashMap<>();
		if (content != null && !content.isBlank()) {
			meta.put("message", content);
		}
		String metaJson = writeMetadata(meta);

		Activity activity = new Activity();
		activity.setPocketId(pocketId);
		activity.setActorUserId(actorUserId);
		activity.setEventType(eventType);
		activity.setEntityType(entityType);
		activity.setEntityId(entityId);
		activity.setMetadata(metaJson);
		activity.setCreatedAt(LocalDateTime.now());
		activityMapper.insert(activity);

		Map<Long, UserInfo> profiles = resolveUserProfiles(Collections.singleton(actorUserId));
		UserInfo author = profiles.getOrDefault(actorUserId, new UserInfo("User " + actorUserId, "US-" + actorUserId, null));

		PocketActivityDTO eventDTO = PocketActivityDTO.builder()
				.id(activity.getId())
				.pocketId(pocketId)
				.actorUserId(actorUserId)
				.actorName(author.name)
				.actorUserCode(author.code)
				.actorAvatarUrl(author.avatar)
				.eventType(eventType)
				.content(content != null ? content : "")
				.entityType(entityType)
				.entityId(entityId)
				.metadata(meta)
				.comments(new ArrayList<>())
				.reactions(new ArrayList<>())
				.createdAt(activity.getCreatedAt())
				.build();

		if (pocketStreamManager != null) {
			try {
				pocketStreamManager.broadcastActivity(pocketId, eventDTO);
			} catch (Exception e) {
				log.debug("Stream broadcast event failed: {}", e.getMessage());
			}
		}

		return eventDTO;
	}

	private List<Long> getOtherPocketMemberIds(Long pocketId, Long ownerId, Long currentUserId) {
		Set<Long> memberIds = new HashSet<>();
		if (ownerId != null) memberIds.add(ownerId);

		List<PocketUser> pocketUsers = pocketUserMapper.selectList(
				new LambdaQueryWrapper<PocketUser>().eq(PocketUser::getPocketId, pocketId)
		);
		for (PocketUser pu : pocketUsers) {
			memberIds.add(pu.getUserId());
		}

		memberIds.remove(currentUserId);
		return new ArrayList<>(memberIds);
	}

	private Map<Long, UserInfo> resolveUserProfiles(Set<Long> userIds) {
		Map<Long, UserInfo> map = new HashMap<>();
		if (userIds == null || userIds.isEmpty()) return map;

		for (Long uid : userIds) {
			String name = "User " + uid;
			String code = "US-" + uid;
			String avatar = null;
			try {
				if (userClient != null) {
					BaseResponse<UserDto> resp = userClient.getById(uid);
					if (resp != null && resp.getData() != null) {
						UserDto u = resp.getData();
						if (u.getEmail() != null) {
							name = u.getEmail().split("@")[0];
						}
					}
				}
			} catch (Exception ignored) {
			}
			map.put(uid, new UserInfo(name, code, avatar));
		}
		return map;
	}

	private Map<String, Object> parseMetadata(String json) {
		if (json == null || json.isBlank()) return Collections.emptyMap();
		try {
			return objectMapper.readValue(json, new TypeReference<Map<String, Object>>() {});
		} catch (Exception e) {
			return Collections.emptyMap();
		}
	}

	private String writeMetadata(Map<String, Object> map) {
		if (map == null || map.isEmpty()) return "{}";
		try {
			return objectMapper.writeValueAsString(map);
		} catch (Exception e) {
			return "{}";
		}
	}

	private static class UserInfo {
		final String name;
		final String code;
		final String avatar;

		UserInfo(String name, String code, String avatar) {
			this.name = name;
			this.code = code;
			this.avatar = avatar;
		}
	}
}
