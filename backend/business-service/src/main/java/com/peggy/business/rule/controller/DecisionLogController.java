package com.peggy.business.rule.controller;

import com.peggy.business.rule.converter.DecisionLogConverter;
import com.peggy.business.rule.dto.DecisionLogDTO;
import com.peggy.business.rule.entity.DecisionLog;
import com.peggy.business.rule.service.DecisionLogService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Read-only endpoint over {@code decision_logs} - these records are only written
 * by the rule evaluation engine when evaluating transactions.
 */
@RestController
@RequestMapping("/api/decision-logs")
@RequiredArgsConstructor
public class DecisionLogController {

	private final DecisionLogService decisionLogService;
	private final DecisionLogConverter decisionLogConverter;

	@GetMapping
	public BaseResponse<List<DecisionLogDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false) Long transactionId) {
		List<DecisionLog> list = transactionId != null
				? decisionLogService.listByTransactionId(transactionId)
				: decisionLogService.listByUserId(userId);
		return BaseResponse.ok(list.stream().map(decisionLogConverter::toDto).toList());
	}
}
