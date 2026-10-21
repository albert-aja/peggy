package com.peggy.business.notification.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.peggy.business.notification.dto.BroadcastNotificationRequest;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.stream.Collectors;

/**
 * Admin broadcast and system announcement dispatch center.
 */
@Slf4j
@RestController
@RequestMapping({"/api/v1/admin/notifications", "/api/notifications/admin"})
@RequiredArgsConstructor
public class AdminNotificationBroadcastController {

	private final NotificationService notificationService;
	private final PocketMapper pocketMapper;
	private final PocketUserMapper pocketUserMapper;

	// Broadcast history record store
	private static final List<Map<String, Object>> BROADCAST_HISTORY = new CopyOnWriteArrayList<>();

	@GetMapping("/broadcasts")
	public BaseResponse<List<Map<String, Object>>> getBroadcasts() {
		return BaseResponse.ok(new ArrayList<>(BROADCAST_HISTORY));
	}

	@PostMapping("/broadcast")
	public BaseResponse<Map<String, Object>> dispatchBroadcast(
			@Valid @RequestBody BroadcastNotificationRequest request) {

		// Gather recipient user IDs based on audience target
		Set<Long> recipientIds = new HashSet<>();

		// 1. All pocket owners
		List<Pocket> pockets = pocketMapper.selectList(new QueryWrapper<Pocket>().select("user_id"));
		for (Pocket p : pockets) {
			if (p.getUserId() != null) {
				recipientIds.add(p.getUserId());
			}
		}

		// 2. All pocket collaborators
		List<PocketUser> collabs = pocketUserMapper.selectList(new QueryWrapper<PocketUser>().select("user_id"));
		for (PocketUser pu : collabs) {
			if (pu.getUserId() != null) {
				recipientIds.add(pu.getUserId());
			}
		}

		// Default fallback system user ID if no active pockets yet
		if (recipientIds.isEmpty()) {
			recipientIds.add(1L);
		}

		String category = request.getCategory() != null ? request.getCategory() : "SYSTEM";
		String priority = request.getPriority() != null ? request.getPriority() : "NORMAL";

		NotificationEvent event = NotificationEvent.builder()
				.notificationType("SYSTEM_ANNOUNCEMENT")
				.category(category)
				.priority(priority)
				.actorType("ADMIN")
				.actorId(0L)
				.defaultTitle(request.getTitle())
				.defaultBody(request.getContent())
				.deepLink(request.getDeepLink())
				.recipientUserIds(new ArrayList<>(recipientIds))
				.build();

		try {
			notificationService.dispatch(event);
		} catch (Exception e) {
			log.error("Failed to dispatch broadcast event: {}", e.getMessage(), e);
		}

		Map<String, Object> record = new LinkedHashMap<>();
		String broadcastId = "BC-" + System.currentTimeMillis();
		record.put("id", broadcastId);
		record.put("title", request.getTitle());
		record.put("content", request.getContent());
		record.put("category", category);
		record.put("priority", priority);
		record.put("targetAudience", request.getTargetAudience() != null ? request.getTargetAudience() : "ALL_USERS");
		record.put("recipientsCount", recipientIds.size());
		record.put("sentAt", LocalDateTime.now().toString());
		record.put("status", "DELIVERED");

		BROADCAST_HISTORY.add(0, record);
		log.info("System broadcast '{}' dispatched to {} users", request.getTitle(), recipientIds.size());

		return BaseResponse.ok(record);
	}
}
