package com.peggy.business.email;

import com.peggy.business.email.controller.EmailDigestController;
import com.peggy.business.email.dto.EmailSendResultDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.dto.UserEmailPreferenceDTO;
import com.peggy.business.email.service.EmailService;
import com.peggy.business.email.service.MonthlyDigestCalculationService;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.time.YearMonth;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EmailDigestControllerTest {

	@Mock
	private UserEmailPreferenceService preferenceService;

	@Mock
	private MonthlyDigestCalculationService calculationService;

	@Mock
	private EmailService emailService;

	@InjectMocks
	private EmailDigestController controller;

	private final Long testUserId = 77L;

	@Test
	void testGetPreferences() {
		UserEmailPreferenceDTO pref = UserEmailPreferenceDTO.builder()
				.userId(testUserId)
				.email("user77@peggy.app")
				.monthlyDigestEnabled(true)
				.build();
		when(preferenceService.getPreferenceByUserId(testUserId)).thenReturn(pref);

		BaseResponse<UserEmailPreferenceDTO> resp = controller.getPreferences(testUserId);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals("user77@peggy.app", resp.getData().getEmail());
	}

	@Test
	void testUpdatePreferences() {
		UserEmailPreferenceDTO input = UserEmailPreferenceDTO.builder()
				.email("new@peggy.app")
				.monthlyDigestEnabled(false)
				.build();
		when(preferenceService.updatePreference(eq(testUserId), any())).thenReturn(input);

		BaseResponse<UserEmailPreferenceDTO> resp = controller.updatePreferences(testUserId, input);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertFalse(resp.getData().getMonthlyDigestEnabled());
	}

	@Test
	void testPreviewDigest() {
		MonthlyDigestDTO digest = MonthlyDigestDTO.builder()
				.userId(testUserId)
				.periodTitle("September 2026")
				.htmlContent("<html>Preview</html>")
				.build();
		when(calculationService.calculateMonthlyDigest(eq(testUserId), any())).thenReturn(digest);

		BaseResponse<MonthlyDigestDTO> resp = controller.previewDigest(testUserId, "2026-09");

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals("September 2026", resp.getData().getPeriodTitle());
	}

	@Test
	void testSendDigest() {
		MonthlyDigestDTO digest = MonthlyDigestDTO.builder()
				.userId(testUserId)
				.userEmail("user77@peggy.app")
				.periodTitle("September 2026")
				.htmlContent("<p>content</p>")
				.textContent("content")
				.build();
		when(calculationService.calculateMonthlyDigest(eq(testUserId), any())).thenReturn(digest);

		EmailSendResultDTO sendResult = EmailSendResultDTO.builder()
				.success(true)
				.recipientEmail("user77@peggy.app")
				.message("Sent successfully")
				.sentAt(LocalDateTime.now())
				.build();
		when(emailService.sendEmail(anyString(), anyString(), anyString(), anyString(), anyString()))
				.thenReturn(sendResult);

		BaseResponse<EmailSendResultDTO> resp = controller.sendDigest(testUserId, "2026-09", null);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertTrue(resp.getData().getSuccess());
		verify(preferenceService).markDigestSent(eq(testUserId), any());
	}
}
