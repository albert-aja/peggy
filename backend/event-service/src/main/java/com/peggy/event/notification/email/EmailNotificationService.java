package com.peggy.event.notification.email;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

/**
 * Service for delivering email notifications to users.
 */
@Slf4j
@Service
public class EmailNotificationService {

	public void sendEmail(String toEmail, String subject, String body) {
		log.info("Sending email to {}: subject='{}'", toEmail, subject);
		// Simulated email dispatch (SMTP/SendGrid provider)
	}
}
