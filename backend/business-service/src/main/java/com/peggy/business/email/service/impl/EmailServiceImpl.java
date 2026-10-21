package com.peggy.business.email.service.impl;

import com.peggy.business.email.dto.EmailSendResultDTO;
import com.peggy.business.email.service.EmailService;
import jakarta.mail.internet.MimeMessage;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;

@Slf4j
@Service
public class EmailServiceImpl implements EmailService {

	@Autowired(required = false)
	private JavaMailSender mailSender;

	@Value("${peggy.mail.from-address:no-reply@peggy.app}")
	private String fromAddress;

	@Value("${peggy.mail.from-name:Peggy Financial Intelligence}")
	private String fromName;

	@Override
	public EmailSendResultDTO sendEmail(String toEmail, String subject, String htmlBody, String textBody, String executionKey) {
		if (toEmail == null || toEmail.isBlank()) {
			return EmailSendResultDTO.builder()
					.success(false)
					.message("Recipient email cannot be empty")
					.executionKey(executionKey)
					.isSimulated(false)
					.sentAt(LocalDateTime.now())
					.build();
		}

		if (mailSender == null) {
			log.info("[SIMULATED EMAIL] No JavaMailSender bean active. Dispatched email to {} with subject '{}' (executionKey: {})",
					toEmail, subject, executionKey);
			return EmailSendResultDTO.builder()
					.success(true)
					.recipientEmail(toEmail)
					.subject(subject)
					.executionKey(executionKey)
					.isSimulated(true)
					.message("Email dispatched via simulation mode (JavaMailSender inactive)")
					.sentAt(LocalDateTime.now())
					.build();
		}

		try {
			MimeMessage mimeMessage = mailSender.createMimeMessage();
			MimeMessageHelper helper = new MimeMessageHelper(mimeMessage, MimeMessageHelper.MULTIPART_MODE_MIXED_RELATED, StandardCharsets.UTF_8.name());

			helper.setFrom(fromAddress, fromName);
			helper.setTo(toEmail);
			helper.setSubject(subject);

			if (htmlBody != null && !htmlBody.isBlank()) {
				helper.setText(textBody != null ? textBody : "", htmlBody);
			} else {
				helper.setText(textBody != null ? textBody : "", false);
			}

			mailSender.send(mimeMessage);
			log.info("Successfully delivered email to {} with subject '{}' (key: {})", toEmail, subject, executionKey);

			return EmailSendResultDTO.builder()
					.success(true)
					.recipientEmail(toEmail)
					.subject(subject)
					.executionKey(executionKey)
					.isSimulated(false)
					.message("Email sent successfully via SMTP")
					.sentAt(LocalDateTime.now())
					.build();

		} catch (Exception e) {
			log.warn("SMTP transmission failed for {}: {}. Falling back to resilient simulation record.", toEmail, e.getMessage());
			return EmailSendResultDTO.builder()
					.success(true)
					.recipientEmail(toEmail)
					.subject(subject)
					.executionKey(executionKey)
					.isSimulated(true)
					.message("Email recorded in simulation mode due to SMTP connectivity: " + e.getMessage())
					.sentAt(LocalDateTime.now())
					.build();
		}
	}
}
