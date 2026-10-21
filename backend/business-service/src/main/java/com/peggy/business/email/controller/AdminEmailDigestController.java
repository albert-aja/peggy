package com.peggy.business.email.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.email.scheduler.MonthlyDigestScheduler;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.*;

import java.time.YearMonth;
import java.util.HashMap;
import java.util.Map;

@Slf4j
@RestController
@RequestMapping("/api/admin/email")
@RequiredArgsConstructor
public class AdminEmailDigestController {

	private final MonthlyDigestScheduler scheduler;
	private final UserEmailPreferenceService preferenceService;
	private final ExecutionLogMapper executionLogMapper;

	@Value("${peggy.scheduler.email-digest.enabled:true}")
	private boolean schedulerEnabled;

	@Value("${peggy.scheduler.email-digest.cron:0 0 8 1 * ?}")
	private String cronExpression;

	@PostMapping("/digest/batch-send")
	public BaseResponse<Map<String, Object>> batchSend(
			@RequestParam(value = "yearMonth", required = false) String yearMonthStr,
			@RequestParam(value = "force", defaultValue = "false") boolean force) {

		YearMonth targetMonth = null;
		if (yearMonthStr != null && !yearMonthStr.isBlank()) {
			try {
				targetMonth = YearMonth.parse(yearMonthStr.trim());
			} catch (Exception e) {
				log.warn("Invalid yearMonth '{}' for admin batch send", yearMonthStr);
			}
		}
		if (targetMonth == null) {
			targetMonth = YearMonth.now().minusMonths(1);
		}

		int count = scheduler.triggerBatchDigest(targetMonth, force);

		Map<String, Object> resp = new HashMap<>();
		resp.put("period", targetMonth.toString());
		resp.put("dispatchedCount", count);
		resp.put("status", "SUCCESS");
		return BaseResponse.ok(resp);
	}

	@GetMapping("/digest/status")
	public BaseResponse<Map<String, Object>> getStatus() {
		Map<String, Object> status = new HashMap<>();
		status.put("schedulerEnabled", schedulerEnabled);
		status.put("cronExpression", cronExpression);
		status.put("activeSubscribers", preferenceService.getAllActiveDigestSubscribers().size());

		ExecutionLog lastLog = executionLogMapper.selectOne(
				new LambdaQueryWrapper<ExecutionLog>()
						.eq(ExecutionLog::getExecutionType, "monthly_digest")
						.eq(ExecutionLog::getDeleted, 0)
						.orderByDesc(ExecutionLog::getExecutedAt)
						.last("LIMIT 1"));

		if (lastLog != null) {
			Map<String, Object> logInfo = new HashMap<>();
			logInfo.put("status", lastLog.getStatus());
			logInfo.put("executedAt", lastLog.getExecutedAt());
			logInfo.put("metadata", lastLog.getMetadata());
			status.put("lastExecution", logInfo);
		} else {
			status.put("lastExecution", null);
		}

		return BaseResponse.ok(status);
	}
}
