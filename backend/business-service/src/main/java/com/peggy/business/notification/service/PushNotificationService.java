package com.peggy.business.notification.service;

import com.peggy.business.notification.dto.DeviceTokenRegistrationRequest;
import com.peggy.business.notification.entity.UserDeviceToken;

import java.util.List;
import java.util.Map;

/**
 * Service contract for managing user device tokens and sending push notifications via FCM.
 */
public interface PushNotificationService {

	/**
	 * Register or update an FCM device token for a user.
	 */
	UserDeviceToken registerDeviceToken(Long userId, DeviceTokenRegistrationRequest request);

	/**
	 * Unregister an FCM device token for a user (e.g. on logout).
	 */
	void unregisterDeviceToken(Long userId, String token);

	/**
	 * List active registered device tokens for a user.
	 */
	List<UserDeviceToken> getActiveDeviceTokens(Long userId);

	/**
	 * Send push notification to a single user, checking preferences and active device tokens.
	 *
	 * @return true if at least one device token received the push message.
	 */
	boolean sendPushToUser(Long userId, String title, String body, Map<String, String> data, String category);

	/**
	 * Send push notification to multiple users in batch.
	 *
	 * @return total number of devices pushed successfully.
	 */
	int sendPushToUsers(List<Long> userIds, String title, String body, Map<String, String> data, String category);
}
