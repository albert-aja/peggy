package com.peggy.business.email.scheduler;

import com.peggy.business.email.dto.EmailSendResultDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.entity.UserEmailPreference;
import com.peggy.business.email.service.EmailService;
import com.peggy.business.email.service.MonthlyDigestCalculationService;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.time.YearMonth;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.TimeUnit;

/**
 * Scheduled cron engine that automatically calculates and dispatches
 * monthly financial insight digests to opted-in Peggy users.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class MonthlyDigestScheduler {

	private final MonthlyDigestCalculationService calculationService;
	private final UserEmailPreferenceService preferenceService;
	private final EmailService emailService;
	private final ExecutionLogMapper executionLogMapper;

	@Autowired(required = false)
	private RedisService redisService;

	@Value("${peggy.scheduler.email-digest.enabled:true}")
	private boolean schedulerEnabled;

	/**
	 * Automatically fires at 08:00 on the 1st day of each month.
	 */
	@Scheduled(cron = "${peggy.scheduler.email-digest.cron:0 0 8 1 * ?}")
	public void scheduledMonthlyDigest() {
		if (!schedulerEnabled) {
			log.info("Monthly email digest scheduler is disabled by configuration");
			return;
		}

		YearMonth previousMonth = YearMonth.now().minusMonths(1);
		log.info("Triggering automated monthly financial digest run for period: {}", previousMonth);
		triggerBatchDigest(previousMonth, false);
	}

	/**
	 * Execute batch monthly digest delivery for a given period.
	 *
	 * @param targetMonth Target period
	 * @param forceRun    Whether to bypass distributed idempotency lock
	 * @return Count of successfully delivered digests
	 */
	public int triggerBatchDigest(YearMonth targetMonth, boolean forceRun) {
		if (targetMonth == null) {
			targetMonth = YearMonth.now().minusMonths(1);
		}

		String lockKey = "IDEMPOTENCY:EMAIL_DIGEST:" + targetMonth;
		String lockToken = UUID.randomUUID().toString();

		if (!forceRun && redisService != null) {
			boolean acquired = redisService.setIfAbsent(lockKey, lockToken, 24, TimeUnit.HOURS);
			if (!acquired) {
				log.warn("Monthly digest for period {} already executing or executed. Lock active at '{}'. Skipping.", targetMonth, lockKey);
				return 0;
			}
		}

		long startTime = System.currentTimeMillis();
		List<UserEmailPreference> subscribers = preferenceService.getAllActiveDigestSubscribers();
		int totalSubscribers = subscribers.size();
		int dispatchedCount = 0;

		log.info("Starting monthly digest distribution for {} subscribers in period {}", totalSubscribers, targetMonth);

		for (UserEmailPreference sub : subscribers) {
			try {
				Long userId = sub.getUserId();
				String targetEmail = sub.getEmail();
				if (targetEmail == null || targetEmail.isBlank()) {
					continue;
				}

				MonthlyDigestDTO digest = calculationService.calculateMonthlyDigest(userId, targetMonth);
				String subject = "🐷 Your Peggy Monthly Financial Digest — " + digest.getPeriodTitle();
				String execKey = "digest-" + userId + "-" + targetMonth;

				EmailSendResultDTO result = emailService.sendEmail(
						targetEmail,
						subject,
						digest.getHtmlContent(),
						digest.getTextContent(),
						execKey);

				if (Boolean.TRUE.equals(result.getSuccess())) {
					preferenceService.markDigestSent(userId, LocalDateTime.now());
					dispatchedCount++;
				}
			} catch (Exception e) {
				log.error("Failed to generate/send monthly digest for user {}: {}", sub.getUserId(), e.getMessage(), e);
			}
		}

		long elapsed = System.currentTimeMillis() - startTime;
		log.info("Completed monthly digest run for {}: dispatched {}/{} in {}ms",
				targetMonth, dispatchedCount, totalSubscribers, elapsed);

		// Record execution audit log
		try {
			ExecutionLog auditLog = new ExecutionLog();
			auditLog.setExecutionType("monthly_digest");
			auditLog.setExecutionKey("monthly-digest-batch-" + targetMonth);
			auditLog.setStatus(dispatchedCount > 0 || totalSubscribers == 0 ? "SUCCESS" : "PARTIAL");
			auditLog.setExecutedAt(LocalDateTime.now());
			auditLog.setCreateTime(LocalDateTime.now());
			auditLog.setUpdateTime(LocalDateTime.now());
			auditLog.setDeleted(0);
			auditLog.setMetadata(String.format("{\"period\":\"%s\",\"subscribers\":%d,\"dispatched\":%d,\"durationMs\":%d}",
					targetMonth, totalSubscribers, dispatchedCount, elapsed));

			executionLogMapper.insert(auditLog);
		} catch (Exception e) {
			log.warn("Failed to persist execution log for monthly digest: {}", e.getMessage());
		}

		return dispatchedCount;
	}
}
