package com.peggy.business.recurring.scheduler;

import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.entity.InterestSource;
import com.peggy.business.recurring.entity.RecurringRule;
import com.peggy.business.recurring.service.ExecutionLogService;
import com.peggy.business.recurring.service.InterestSourceService;
import com.peggy.business.recurring.service.RecurringRuleService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

@Slf4j
@Component
@RequiredArgsConstructor
public class RecurringExecutionScheduler {

	private final RecurringRuleService recurringRuleService;
	private final InterestSourceService interestSourceService;
	private final ExecutionLogService executionLogService;
	private final TransactionService transactionService;
	private final PocketService pocketService;

	private static final DateTimeFormatter KEY_FMT = DateTimeFormatter.ofPattern("yyyyMMddHHmm");

	@Scheduled(cron = "${peggy.scheduler.recurring.cron:0 * * * * ?}")
	public int processDueItems() {
		LocalDateTime now = LocalDateTime.now();
		int count = processRecurringRules(now);
		count += processInterestSources(now);
		return count;
	}

	public boolean executeSingleRule(Long ruleId) {
		RecurringRule rule = recurringRuleService.getById(ruleId);
		if (rule == null) {
			return false;
		}
		LocalDateTime now = LocalDateTime.now();
		String executionKey = String.format("manual-recurring-%d-%s", rule.getId(), now.format(KEY_FMT));
		try {
			Transaction tx = new Transaction();
			tx.setPocketId(rule.getPocketId());
			tx.setAmount(rule.getAmount());
			tx.setType(rule.getType());
			tx.setCategoryId(rule.getCategoryId());
			tx.setSource("recurring");
			tx.setStatus("completed");
			tx.setExecutionKey(executionKey);
			tx.setTransactionTime(now);
			tx.setCompletedAt(now);

			transactionService.createTransaction(rule.getUserId(), tx);
			logExecution(rule.getUserId(), "recurring", rule.getId(), executionKey, "success", null, now);

			rule.setNextExecutionAt(calculateNextRuleExecution(rule, now));
			recurringRuleService.updateById(rule);
			return true;
		} catch (Exception e) {
			log.error("Failed to manually execute recurring rule id={}", rule.getId(), e);
			logExecution(rule.getUserId(), "recurring", rule.getId(), executionKey, "failed", e.getMessage(), now);
			return false;
		}
	}

	private int processRecurringRules(LocalDateTime now) {
		List<RecurringRule> dueRules = recurringRuleService.listDue(now);
		int processed = 0;
		for (RecurringRule rule : dueRules) {
			String executionKey = String.format("recurring-%d-%s", rule.getId(), now.format(KEY_FMT));
			try {
				Transaction tx = new Transaction();
				tx.setPocketId(rule.getPocketId());
				tx.setAmount(rule.getAmount());
				tx.setType(rule.getType());
				tx.setCategoryId(rule.getCategoryId());
				tx.setSource("recurring");
				tx.setStatus("completed");
				tx.setExecutionKey(executionKey);
				tx.setTransactionTime(now);
				tx.setCompletedAt(now);

				transactionService.createTransaction(rule.getUserId(), tx);
				logExecution(rule.getUserId(), "recurring", rule.getId(), executionKey, "success", null, now);

				rule.setNextExecutionAt(calculateNextRuleExecution(rule, now));
				recurringRuleService.updateById(rule);
				processed++;
			} catch (Exception e) {
				log.error("Failed to execute recurring rule id={}", rule.getId(), e);
				logExecution(rule.getUserId(), "recurring", rule.getId(), executionKey, "failed", e.getMessage(), now);
			}
		}
		return processed;
	}

	private int processInterestSources(LocalDateTime now) {
		List<InterestSource> dueSources = interestSourceService.listDue(now);
		int processed = 0;
		for (InterestSource source : dueSources) {
			String executionKey = String.format("interest-%d-%s", source.getId(), now.format(KEY_FMT));
			try {
				Pocket pocket = pocketService.getById(source.getPocketId());
				if (pocket != null && pocket.getBalance() != null
						&& pocket.getBalance().compareTo(BigDecimal.ZERO) > 0
						&& source.getRate() != null) {
					BigDecimal interest = pocket.getBalance()
							.multiply(source.getRate())
							.divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);

					if (interest.compareTo(BigDecimal.ZERO) > 0) {
						Transaction tx = new Transaction();
						tx.setPocketId(source.getPocketId());
						tx.setAmount(interest);
						tx.setType("income");
						tx.setSource("interest");
						tx.setStatus("completed");
						tx.setExecutionKey(executionKey);
						tx.setTransactionTime(now);
						tx.setCompletedAt(now);

						transactionService.createTransaction(source.getUserId(), tx);
					}
				}

				logExecution(source.getUserId(), "interest", source.getId(), executionKey, "success", null, now);
				source.setNextExecutionAt(now.plusMonths(1));
				interestSourceService.updateById(source);
				processed++;
			} catch (Exception e) {
				log.error("Failed to execute interest source id={}", source.getId(), e);
				logExecution(source.getUserId(), "interest", source.getId(), executionKey, "failed", e.getMessage(), now);
			}
		}
		return processed;
	}

	private LocalDateTime calculateNextRuleExecution(RecurringRule rule, LocalDateTime current) {
		int interval = (rule.getInterval() != null && rule.getInterval() > 0) ? rule.getInterval() : 1;
		String freq = rule.getFrequency() != null ? rule.getFrequency().toLowerCase() : "monthly";
		return switch (freq) {
			case "daily" -> current.plusDays(interval);
			case "weekly" -> current.plusWeeks(interval);
			case "monthly" -> current.plusMonths(interval);
			default -> current.plusMonths(interval);
		};
	}

	private void logExecution(
			Long userId, String type, Long referenceId, String key, String status, String meta, LocalDateTime time) {
		ExecutionLog logEntry = new ExecutionLog();
		logEntry.setUserId(userId);
		logEntry.setExecutionType(type);
		logEntry.setReferenceId(referenceId);
		logEntry.setExecutionKey(key);
		logEntry.setStatus(status);
		logEntry.setMetadata(meta);
		logEntry.setExecutedAt(time);
		executionLogService.save(logEntry);
	}
}
