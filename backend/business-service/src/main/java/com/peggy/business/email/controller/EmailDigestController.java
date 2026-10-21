package com.peggy.business.email.controller;

import com.peggy.business.email.dto.EmailSendResultDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.dto.UserEmailPreferenceDTO;
import com.peggy.business.email.service.EmailService;
import com.peggy.business.email.service.MonthlyDigestCalculationService;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.time.YearMonth;

@Slf4j
@RestController
@RequestMapping("/api/email")
@RequiredArgsConstructor
public class EmailDigestController {

	private final UserEmailPreferenceService preferenceService;
	private final MonthlyDigestCalculationService calculationService;
	private final EmailService emailService;

	@GetMapping("/preferences")
	public BaseResponse<UserEmailPreferenceDTO> getPreferences(
			@RequestHeader(value = "X-User-Id", required = false) Long userId) {
		Long effectiveUserId = userId != null ? userId : 1L;
		return BaseResponse.ok(preferenceService.getPreferenceByUserId(effectiveUserId));
	}

	@PutMapping("/preferences")
	public BaseResponse<UserEmailPreferenceDTO> updatePreferences(
			@RequestHeader(value = "X-User-Id", required = false) Long userId,
			@RequestBody UserEmailPreferenceDTO dto) {
		Long effectiveUserId = userId != null ? userId : 1L;
		return BaseResponse.ok(preferenceService.updatePreference(effectiveUserId, dto));
	}

	@GetMapping("/digest/preview")
	public BaseResponse<MonthlyDigestDTO> previewDigest(
			@RequestHeader(value = "X-User-Id", required = false) Long userId,
			@RequestParam(value = "yearMonth", required = false) String yearMonthStr) {
		Long effectiveUserId = userId != null ? userId : 1L;
		YearMonth targetMonth = parseYearMonth(yearMonthStr);
		MonthlyDigestDTO digest = calculationService.calculateMonthlyDigest(effectiveUserId, targetMonth);
		return BaseResponse.ok(digest);
	}

	@PostMapping("/digest/send")
	public BaseResponse<EmailSendResultDTO> sendDigest(
			@RequestHeader(value = "X-User-Id", required = false) Long userId,
			@RequestParam(value = "yearMonth", required = false) String yearMonthStr,
			@RequestParam(value = "targetEmail", required = false) String targetEmailOverride) {
		Long effectiveUserId = userId != null ? userId : 1L;
		YearMonth targetMonth = parseYearMonth(yearMonthStr);

		MonthlyDigestDTO digest = calculationService.calculateMonthlyDigest(effectiveUserId, targetMonth);

		String recipientEmail = (targetEmailOverride != null && !targetEmailOverride.isBlank())
				? targetEmailOverride.trim()
				: digest.getUserEmail();

		String subject = "🐷 Your Peggy Monthly Financial Digest — " + digest.getPeriodTitle();
		String execKey = "manual-digest-" + effectiveUserId + "-" + targetMonth + "-" + System.currentTimeMillis();

		EmailSendResultDTO result = emailService.sendEmail(
				recipientEmail,
				subject,
				digest.getHtmlContent(),
				digest.getTextContent(),
				execKey);

		if (Boolean.TRUE.equals(result.getSuccess())) {
			preferenceService.markDigestSent(effectiveUserId, LocalDateTime.now());
		}

		return BaseResponse.ok(result);
	}

	private YearMonth parseYearMonth(String str) {
		if (str != null && !str.isBlank()) {
			try {
				return YearMonth.parse(str.trim());
			} catch (Exception e) {
				log.warn("Invalid yearMonth '{}', falling back to previous month", str);
			}
		}
		return YearMonth.now().minusMonths(1);
	}
}
