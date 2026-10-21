package com.peggy.business.recurring;

import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.entity.InterestSource;
import com.peggy.business.recurring.entity.RecurringRule;
import com.peggy.business.recurring.scheduler.RecurringExecutionScheduler;
import com.peggy.business.recurring.service.ExecutionLogService;
import com.peggy.business.recurring.service.InterestSourceService;
import com.peggy.business.recurring.service.RecurringRuleService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RecurringExecutionSchedulerTest {

	@Mock
	private RecurringRuleService recurringRuleService;

	@Mock
	private InterestSourceService interestSourceService;

	@Mock
	private ExecutionLogService executionLogService;

	@Mock
	private TransactionService transactionService;

	@Mock
	private PocketService pocketService;

	private RecurringExecutionScheduler scheduler;

	@BeforeEach
	void setUp() {
		scheduler = new RecurringExecutionScheduler(
				recurringRuleService,
				interestSourceService,
				executionLogService,
				transactionService,
				pocketService
		);
	}

	@Test
	@DisplayName("processDueItems executes due recurring rules and updates next execution time")
	void testProcessDueItems_ProcessesRecurringRules() {
		LocalDateTime now = LocalDateTime.now();
		RecurringRule rule = new RecurringRule();
		rule.setId(101L);
		rule.setUserId(1L);
		rule.setPocketId(201L);
		rule.setAmount(BigDecimal.valueOf(150000));
		rule.setType("expense");
		rule.setCategoryId(10L);
		rule.setFrequency("monthly");
		rule.setInterval(1);
		rule.setNextExecutionAt(now.minusMinutes(5));

		when(recurringRuleService.listDue(any())).thenReturn(List.of(rule));
		when(interestSourceService.listDue(any())).thenReturn(Collections.emptyList());

		int count = scheduler.processDueItems();

		assertThat(count).isEqualTo(1);
		verify(transactionService, times(1)).createTransaction(eq(1L), any(Transaction.class));
		verify(executionLogService, times(1)).save(any(ExecutionLog.class));
		verify(recurringRuleService, times(1)).updateById(rule);
		assertThat(rule.getNextExecutionAt()).isAfter(now);
	}

	@Test
	@DisplayName("executeSingleRule executes rule manually on demand")
	void testExecuteSingleRule_Success() {
		RecurringRule rule = new RecurringRule();
		rule.setId(102L);
		rule.setUserId(2L);
		rule.setPocketId(202L);
		rule.setAmount(BigDecimal.valueOf(50000));
		rule.setType("income");
		rule.setFrequency("weekly");
		rule.setInterval(1);

		when(recurringRuleService.getById(102L)).thenReturn(rule);

		boolean success = scheduler.executeSingleRule(102L);

		assertThat(success).isTrue();
		verify(transactionService, times(1)).createTransaction(eq(2L), any(Transaction.class));
		verify(executionLogService, times(1)).save(any(ExecutionLog.class));
		verify(recurringRuleService, times(1)).updateById(rule);
	}

	@Test
	@DisplayName("executeSingleRule returns false when rule does not exist")
	void testExecuteSingleRule_NotFound() {
		when(recurringRuleService.getById(999L)).thenReturn(null);

		boolean success = scheduler.executeSingleRule(999L);

		assertThat(success).isFalse();
		verify(transactionService, never()).createTransaction(any(), any());
	}
}
