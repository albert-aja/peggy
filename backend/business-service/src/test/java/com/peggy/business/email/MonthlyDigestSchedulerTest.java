package com.peggy.business.email;

import com.peggy.business.email.dto.EmailSendResultDTO;
import com.peggy.business.email.dto.MonthlyDigestDTO;
import com.peggy.business.email.entity.UserEmailPreference;
import com.peggy.business.email.scheduler.MonthlyDigestScheduler;
import com.peggy.business.email.service.EmailService;
import com.peggy.business.email.service.MonthlyDigestCalculationService;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;
import java.time.YearMonth;
import java.util.List;
import java.util.concurrent.TimeUnit;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MonthlyDigestSchedulerTest {

	@Mock
	private MonthlyDigestCalculationService calculationService;

	@Mock
	private UserEmailPreferenceService preferenceService;

	@Mock
	private EmailService emailService;

	@Mock
	private ExecutionLogMapper executionLogMapper;

	@Mock
	private RedisService redisService;

	@InjectMocks
	private MonthlyDigestScheduler scheduler;

	private final YearMonth testMonth = YearMonth.of(2026, 8);

	@BeforeEach
	void setUp() {
		ReflectionTestUtils.setField(scheduler, "schedulerEnabled", true);
		ReflectionTestUtils.setField(scheduler, "redisService", redisService);
	}

	@Test
	void testTriggerBatchDigestDispatchesEmailsAndRecordsAudit() {
		UserEmailPreference sub1 = UserEmailPreference.builder()
				.userId(1L)
				.email("user1@peggy.app")
				.monthlyDigestEnabled(true)
				.build();
		UserEmailPreference sub2 = UserEmailPreference.builder()
				.userId(2L)
				.email("user2@peggy.app")
				.monthlyDigestEnabled(true)
				.build();

		when(redisService.setIfAbsent(anyString(), anyString(), anyLong(), any(TimeUnit.class))).thenReturn(true);
		when(preferenceService.getAllActiveDigestSubscribers()).thenReturn(List.of(sub1, sub2));

		MonthlyDigestDTO mockDigest = MonthlyDigestDTO.builder()
				.periodTitle("August 2026")
				.htmlContent("<p>Html content</p>")
				.textContent("Text content")
				.build();
		when(calculationService.calculateMonthlyDigest(anyLong(), eq(testMonth))).thenReturn(mockDigest);

		EmailSendResultDTO successResult = EmailSendResultDTO.builder()
				.success(true)
				.message("Sent")
				.sentAt(LocalDateTime.now())
				.build();
		when(emailService.sendEmail(anyString(), anyString(), anyString(), anyString(), anyString()))
				.thenReturn(successResult);

		int count = scheduler.triggerBatchDigest(testMonth, false);

		assertEquals(2, count);
		verify(emailService, times(2)).sendEmail(anyString(), contains("August 2026"), anyString(), anyString(), anyString());
		verify(preferenceService, times(2)).markDigestSent(anyLong(), any());
		verify(executionLogMapper, times(1)).insert(any(ExecutionLog.class));
	}

	@Test
	void testTriggerBatchDigestSkipsWhenLocked() {
		when(redisService.setIfAbsent(anyString(), anyString(), anyLong(), any(TimeUnit.class))).thenReturn(false);

		int count = scheduler.triggerBatchDigest(testMonth, false);

		assertEquals(0, count);
		verify(preferenceService, never()).getAllActiveDigestSubscribers();
		verify(emailService, never()).sendEmail(anyString(), anyString(), anyString(), anyString(), anyString());
	}

	@Test
	void testTriggerBatchDigestForceBypassesLock() {
		when(preferenceService.getAllActiveDigestSubscribers()).thenReturn(List.of());

		int count = scheduler.triggerBatchDigest(testMonth, true);

		assertEquals(0, count);
		verify(redisService, never()).setIfAbsent(anyString(), anyString(), anyLong(), any(TimeUnit.class));
		verify(preferenceService, times(1)).getAllActiveDigestSubscribers();
	}
}
