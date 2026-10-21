package com.peggy.event.notification.sms;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

/**
 * Service for delivering SMS alerts via Twilio/telecom provider.
 */
@Slf4j
@Service
public class SmsNotificationService {

	public void sendSms(String phoneNumber, String message) {
		log.info("Sending SMS to {}: message='{}'", phoneNumber, message);
		// Simulated SMS dispatch
	}
}
