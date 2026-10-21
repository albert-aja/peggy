package com.peggy.event.notification.push;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

/**
 * Service for delivering mobile push notifications via FCM/APNS.
 */
@Slf4j
@Service
public class PushNotificationService {

	public void sendPush(Long userId, String title, String body) {
		log.info("Sending push notification to userId={}: title='{}', body='{}'", userId, title, body);
		// Simulated push notification dispatch
	}
}
