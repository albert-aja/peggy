package com.peggy.event.handler;

import com.peggy.event.notification.email.EmailNotificationService;
import com.peggy.event.notification.inapp.InAppNotificationService;
import com.peggy.event.notification.push.PushNotificationService;
import com.peggy.shared.events.TransactionCreatedEvent;
import com.peggy.shared.events.UserCreatedEvent;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;

/**
 * Event dispatcher that routes domain events to notification and downstream processing channels.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EventHandler {

	private final InAppNotificationService inAppNotificationService;
	private final EmailNotificationService emailNotificationService;
	private final PushNotificationService pushNotificationService;

	private static final BigDecimal LARGE_AMOUNT_THRESHOLD = new BigDecimal("1000000");

	public void handleTransactionCreated(TransactionCreatedEvent event) {
		if (event == null) return;
		log.info("Processing TransactionCreatedEvent: txId={}, userId={}, amount={}, type={}",
				event.getTransactionId(), event.getUserId(), event.getAmount(), event.getType());

		String title = "Transaction Activity";
		String message = String.format("A new %s transaction of %s has been processed.",
				event.getType() != null ? event.getType().name() : "unknown",
				event.getAmount());

		inAppNotificationService.sendNotification(event.getUserId(), title, message);

		if (event.getAmount() != null && event.getAmount().compareTo(LARGE_AMOUNT_THRESHOLD) >= 0) {
			pushNotificationService.sendPush(event.getUserId(), "High Value Transaction",
					"A high-value transaction of " + event.getAmount() + " was recorded.");
		}
	}

	public void handleUserCreated(UserCreatedEvent event) {
		if (event == null) return;
		log.info("Processing UserCreatedEvent: userId={}, email={}", event.getUserId(), event.getEmail());

		inAppNotificationService.sendNotification(event.getUserId(), "Welcome to Peggy!",
				"Welcome aboard! Start by creating your first pocket.");

		if (event.getEmail() != null) {
			emailNotificationService.sendEmail(event.getEmail(), "Welcome to Peggy",
					"Welcome to Peggy! Your account has been successfully set up.");
		}
	}
}
