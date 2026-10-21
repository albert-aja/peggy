package com.peggy.business.recurring.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.recurring.converter.RecurringRuleConverter;
import com.peggy.business.recurring.dto.RecurringRuleDTO;
import com.peggy.business.recurring.entity.RecurringRule;
import com.peggy.business.recurring.scheduler.RecurringExecutionScheduler;
import com.peggy.business.recurring.service.RecurringRuleService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Recurring rule endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/recurring-rules")
@RequiredArgsConstructor
public class RecurringRuleController {

	private final RecurringRuleService recurringRuleService;
	private final RecurringRuleConverter recurringRuleConverter;
	private final RecurringExecutionScheduler executionScheduler;

	@GetMapping
	public BaseResponse<List<RecurringRuleDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(recurringRuleService.listByUserId(userId).stream()
				.map(recurringRuleConverter::toDto)
				.toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<RecurringRuleDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(recurringRuleConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<RecurringRuleDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody RecurringRuleDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		if (dto.getInterval() == null) {
			dto.setInterval(1);
		}
		if (dto.getIsActive() == null) {
			dto.setIsActive(true);
		}
		RecurringRule entity = recurringRuleConverter.toEntity(dto);
		recurringRuleService.save(entity);
		return BaseResponse.ok(recurringRuleConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<RecurringRuleDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody RecurringRuleDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		RecurringRule entity = recurringRuleConverter.toEntity(dto);
		recurringRuleService.updateById(entity);
		return BaseResponse.ok(recurringRuleConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		recurringRuleService.removeById(id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/{id}/execute")
	public BaseResponse<Map<String, Object>> executeNow(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		boolean success = executionScheduler.executeSingleRule(id);
		return BaseResponse.ok(Map.of("ruleId", id, "executed", success));
	}

	@PostMapping("/execute-due")
	public BaseResponse<Map<String, Object>> executeDue() {
		int processedCount = executionScheduler.processDueItems();
		return BaseResponse.ok(Map.of("processedCount", processedCount));
	}

	private RecurringRule requireOwned(Long userId, Long id) {
		RecurringRule entity = recurringRuleService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("RECURRING_RULE_NOT_FOUND", "Recurring rule not found: " + id);
		}
		return entity;
	}
}
