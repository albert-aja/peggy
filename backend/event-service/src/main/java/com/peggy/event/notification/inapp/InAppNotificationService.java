package com.peggy.event.notification.inapp;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

/**
 * Service for delivering in-app notifications and websocket events to users.
 */
@Slf4j
@Service
public class InAppNotificationService {

	public void sendNotification(Long userId, String title, String content) {
		log.info("Sending in-app notification to userId={}: title='{}', content='{}'", userId, title, content);
		// Dispatches websocket/SSE event or persists notification
	}
}
