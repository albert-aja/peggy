package com.peggy.business.notification.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.notification.converter.NotificationConverter;
import com.peggy.business.notification.dto.*;
import com.peggy.business.notification.entity.Notification;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.notification.service.PushNotificationService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * In-app notification endpoints, unread counts, seen/read status, and preference configuration.
 */
@RestController
@RequestMapping("/api/notifications")
@RequiredArgsConstructor
public class NotificationController {

	private final NotificationService notificationService;
	private final NotificationConverter notificationConverter;
	private final PushNotificationService pushNotificationService;

	@GetMapping
	public BaseResponse<List<NotificationDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "category", required = false) String category,
			@RequestParam(value = "isRead", required = false) Boolean isRead,
			@RequestParam(value = "page", defaultValue = "1") int page,
			@RequestParam(value = "size", defaultValue = "20") int size) {
		List<NotificationDTO> list = notificationService.listDetailedByUserId(userId, category, isRead, page, size);
		return BaseResponse.ok(list);
	}

	@GetMapping("/unread-count")
	public BaseResponse<NotificationUnreadCountDTO> getUnreadCount(
			@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(notificationService.getUnreadCount(userId));
	}

	@GetMapping("/{id}")
	public BaseResponse<NotificationDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(notificationConverter.toDto(requireOwned(userId, id)));
	}

	@PutMapping("/{id}/read")
	public BaseResponse<NotificationDTO> markAsRead(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		Notification updated = notificationService.markAsRead(userId, id);
		return BaseResponse.ok(notificationConverter.toDto(updated));
	}

	@PutMapping("/read-all")
	public BaseResponse<Void> markAllAsRead(@RequestHeader("X-User-Id") Long userId) {
		notificationService.markAllAsRead(userId);
		return BaseResponse.ok(null);
	}

	@PutMapping("/seen")
	public BaseResponse<Void> markAsSeen(
			@RequestHeader("X-User-Id") Long userId,
			@RequestBody(required = false) MarkSeenRequest request) {
		List<Long> ids = (request != null) ? request.getNotificationIds() : null;
		notificationService.markAsSeen(userId, ids);
		return BaseResponse.ok(null);
	}

	@GetMapping("/preferences")
	public BaseResponse<List<NotificationPreferenceDTO>> getPreferences(
			@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(notificationService.getPreferences(userId));
	}

	@PutMapping("/preferences")
	public BaseResponse<Void> updatePreference(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody NotificationPreferenceDTO dto) {
		notificationService.updatePreference(userId, dto);
		return BaseResponse.ok(null);
	}

	@GetMapping("/preferences/pocket/{pocketId}")
	public BaseResponse<NotificationPocketPreferenceDTO> getPocketPreference(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable("pocketId") Long pocketId) {
		return BaseResponse.ok(notificationService.getPocketPreference(userId, pocketId));
	}

	@PutMapping("/preferences/pocket/{pocketId}")
	public BaseResponse<Void> updatePocketPreference(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable("pocketId") Long pocketId,
			@Valid @RequestBody NotificationPocketPreferenceDTO dto) {
		notificationService.updatePocketPreference(userId, pocketId, dto);
		return BaseResponse.ok(null);
	}

	@PostMapping("/devices/token")
	public BaseResponse<Void> registerDeviceToken(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody DeviceTokenRegistrationRequest request) {
		pushNotificationService.registerDeviceToken(userId, request);
		return BaseResponse.ok(null);
	}

	@DeleteMapping("/devices/token")
	public BaseResponse<Void> unregisterDeviceToken(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam("token") String token) {
		pushNotificationService.unregisterDeviceToken(userId, token);
		return BaseResponse.ok(null);
	}

	@PostMapping("/test-push")
	public BaseResponse<Boolean> sendTestPush(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "title", defaultValue = "Peggy Test Push") String title,
			@RequestParam(value = "body", defaultValue = "This is a test notification from Peggy Firebase service") String body,
			@RequestParam(value = "category", defaultValue = "SYSTEM") String category) {
		boolean delivered = pushNotificationService.sendPushToUser(userId, title, body, Map.of("source", "test"), category);
		return BaseResponse.ok(delivered);
	}

	@PostMapping
	public BaseResponse<NotificationDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody NotificationDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		if (dto.getIsRead() == null) {
			dto.setIsRead(false);
		}
		Notification entity = notificationConverter.toEntity(dto);
		notificationService.save(entity);
		return BaseResponse.ok(notificationConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		notificationService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Notification requireOwned(Long userId, Long id) {
		Notification entity = notificationService.getById(id);
		if (entity == null) {
			throw new BusinessException("NOTIFICATION_NOT_FOUND", "Notification not found: " + id);
		}
		return entity;
	}
}
