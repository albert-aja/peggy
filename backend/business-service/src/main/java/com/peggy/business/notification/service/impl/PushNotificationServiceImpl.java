package com.peggy.business.notification.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.Notification;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.notification.dto.DeviceTokenRegistrationRequest;
import com.peggy.business.notification.entity.NotificationPreference;
import com.peggy.business.notification.entity.UserDeviceToken;
import com.peggy.business.notification.mapper.NotificationPreferenceMapper;
import com.peggy.business.notification.mapper.UserDeviceTokenMapper;
import com.peggy.business.notification.service.PushNotificationService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class PushNotificationServiceImpl implements PushNotificationService {

	private final UserDeviceTokenMapper deviceTokenMapper;
	private final NotificationPreferenceMapper preferenceMapper;
	private final Optional<FirebaseMessaging> firebaseMessaging;

	@Override
	@Transactional
	public UserDeviceToken registerDeviceToken(Long userId, DeviceTokenRegistrationRequest request) {
		if (userId == null) {
			throw new BusinessException("UNAUTHORIZED", "User must be authenticated");
		}
		if (request == null || request.getToken() == null || request.getToken().isBlank()) {
			throw new BusinessException("INVALID_ARGUMENT", "Device token is required");
		}

		String cleanToken = request.getToken().trim();
		String deviceType = (request.getDeviceType() != null && !request.getDeviceType().isBlank())
				? request.getDeviceType().trim().toUpperCase()
				: "ANDROID";

		LocalDateTime now = LocalDateTime.now();

		UserDeviceToken existing = deviceTokenMapper.selectOne(
				new LambdaQueryWrapper<UserDeviceToken>()
						.eq(UserDeviceToken::getUserId, userId)
						.eq(UserDeviceToken::getToken, cleanToken)
		);

		if (existing != null) {
			existing.setDeleted(0);
			existing.setDeviceType(deviceType);
			if (request.getDeviceName() != null) {
				existing.setDeviceName(request.getDeviceName());
			}
			existing.setLastUsedAt(now);
			existing.setUpdateTime(now);
			deviceTokenMapper.updateById(existing);
			log.info("Refreshed FCM device token for user {} on device {}", userId, deviceType);
			return existing;
		}

		UserDeviceToken newToken = new UserDeviceToken();
		newToken.setUserId(userId);
		newToken.setToken(cleanToken);
		newToken.setDeviceType(deviceType);
		newToken.setDeviceName(request.getDeviceName());
		newToken.setLastUsedAt(now);
		newToken.setCreateTime(now);
		newToken.setUpdateTime(now);
		newToken.setDeleted(0);
		deviceTokenMapper.insert(newToken);
		log.info("Registered new FCM device token for user {} on device {}", userId, deviceType);
		return newToken;
	}

	@Override
	@Transactional
	public void unregisterDeviceToken(Long userId, String token) {
		if (userId == null || token == null || token.isBlank()) {
			return;
		}
		String cleanToken = token.trim();
		UserDeviceToken existing = deviceTokenMapper.selectOne(
				new LambdaQueryWrapper<UserDeviceToken>()
						.eq(UserDeviceToken::getUserId, userId)
						.eq(UserDeviceToken::getToken, cleanToken)
						.eq(UserDeviceToken::getDeleted, 0)
		);
		if (existing != null) {
			existing.setDeleted(1);
			existing.setUpdateTime(LocalDateTime.now());
			deviceTokenMapper.updateById(existing);
			log.info("Unregistered FCM device token for user {}", userId);
		}
	}

	@Override
	public List<UserDeviceToken> getActiveDeviceTokens(Long userId) {
		if (userId == null) {
			return Collections.emptyList();
		}
		return deviceTokenMapper.selectActiveByUserId(userId);
	}

	@Override
	public boolean sendPushToUser(Long userId, String title, String body, Map<String, String> data, String category) {
		if (userId == null || title == null) {
			return false;
		}

		if (isPushMuted(userId, category)) {
			log.debug("Push notification muted for user {} in category {}", userId, category);
			return false;
		}

		List<UserDeviceToken> tokens = getActiveDeviceTokens(userId);
		if (tokens == null || tokens.isEmpty()) {
			log.debug("No active FCM tokens for user {}", userId);
			return false;
		}

		if (firebaseMessaging.isEmpty()) {
			log.info("[MOCK PUSH] Recipient user: {}, Title: '{}', Body: '{}', Category: {}, Tokens count: {}",
					userId, title, body, category, tokens.size());
			return true;
		}

		FirebaseMessaging fcm = firebaseMessaging.get();
		int successCount = 0;

		Map<String, String> safeData = (data != null) ? new HashMap<>(data) : new HashMap<>();
		if (category != null) {
			safeData.putIfAbsent("category", category);
		}

		for (UserDeviceToken dt : tokens) {
			try {
				Message.Builder messageBuilder = Message.builder()
						.setToken(dt.getToken())
						.setNotification(Notification.builder()
								.setTitle(title)
								.setBody(body != null ? body : "")
								.build());

				if (!safeData.isEmpty()) {
					messageBuilder.putAllData(safeData);
				}

				String response = fcm.send(messageBuilder.build());
				log.debug("FCM message sent to user {} token {}: {}", userId, dt.getId(), response);
				successCount++;
			} catch (FirebaseMessagingException e) {
				log.warn("FCM push delivery failed for user {} token {}: {} (code: {})",
						userId, dt.getId(), e.getMessage(), e.getMessagingErrorCode());

				// Prune stale or invalid tokens automatically
				if (e.getMessagingErrorCode() != null) {
					String code = e.getMessagingErrorCode().name();
					if ("UNREGISTERED".equalsIgnoreCase(code) || "INVALID_ARGUMENT".equalsIgnoreCase(code)) {
						dt.setDeleted(1);
						dt.setUpdateTime(LocalDateTime.now());
						deviceTokenMapper.updateById(dt);
						log.info("Pruned stale FCM token {} for user {}", dt.getId(), userId);
					}
				}
			} catch (Exception e) {
				log.error("Unexpected error sending FCM push to user {}: {}", userId, e.getMessage());
			}
		}

		return successCount > 0;
	}

	@Override
	public int sendPushToUsers(List<Long> userIds, String title, String body, Map<String, String> data, String category) {
		if (userIds == null || userIds.isEmpty()) {
			return 0;
		}
		int count = 0;
		for (Long uid : userIds) {
			if (sendPushToUser(uid, title, body, data, category)) {
				count++;
			}
		}
		return count;
	}

	private boolean isPushMuted(Long userId, String category) {
		if (category == null || category.isBlank()) {
			return false;
		}
		NotificationPreference pref = preferenceMapper.selectOne(
				new LambdaQueryWrapper<NotificationPreference>()
						.eq(NotificationPreference::getUserId, userId)
						.eq(NotificationPreference::getCategory, category)
						.eq(NotificationPreference::getChannel, "PUSH")
		);

		if (pref != null) {
			if (Boolean.FALSE.equals(pref.getIsEnabled())) {
				return true;
			}
			if (pref.getQuietHoursStart() != null && pref.getQuietHoursEnd() != null) {
				LocalTime now = LocalTime.now();
				LocalTime start = pref.getQuietHoursStart();
				LocalTime end = pref.getQuietHoursEnd();
				if (start.isBefore(end)) {
					if (!now.isBefore(start) && now.isBefore(end)) {
						return true;
					}
				} else {
					if (!now.isBefore(start) || now.isBefore(end)) {
						return true;
					}
				}
			}
		}
		return false;
	}
}
