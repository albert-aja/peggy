package com.peggy.business.email.service;

import com.peggy.business.email.dto.EmailSendResultDTO;

/**
 * Service contract for email dispatch with HTML support and resilient fallback.
 */
public interface EmailService {

	/**
	 * Send an email message.
	 *
	 * @param toEmail      Recipient email address
	 * @param subject      Subject line
	 * @param htmlBody     Rich HTML content
	 * @param textBody     Fallback plain text
	 * @param executionKey Unique execution/idempotency key
	 * @return EmailSendResultDTO describing outcome
	 */
	EmailSendResultDTO sendEmail(String toEmail, String subject, String htmlBody, String textBody, String executionKey);
}
