package com.peggy.business.rule.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.rule.converter.RuleConditionConverter;
import com.peggy.business.rule.dto.RuleConditionDTO;
import com.peggy.business.rule.entity.Rule;
import com.peggy.business.rule.entity.RuleCondition;
import com.peggy.business.rule.service.RuleConditionService;
import com.peggy.business.rule.service.RuleService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Rule condition endpoints, scoped by checking rule ownership via trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/rule-conditions")
@RequiredArgsConstructor
public class RuleConditionController {

	private final RuleConditionService ruleConditionService;
	private final RuleService ruleService;
	private final RuleConditionConverter ruleConditionConverter;

	@GetMapping
	public BaseResponse<List<RuleConditionDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam Long ruleId) {
		requireRuleOwned(userId, ruleId);
		List<RuleCondition> list = ruleConditionService.listByRuleId(ruleId);
		return BaseResponse.ok(list.stream().map(ruleConditionConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<RuleConditionDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		RuleCondition condition = requireConditionOwned(userId, id);
		return BaseResponse.ok(ruleConditionConverter.toDto(condition));
	}

	@PostMapping
	public BaseResponse<RuleConditionDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody RuleConditionDTO dto) {
		requireRuleOwned(userId, dto.getRuleId());
		dto.setId(null);
		RuleCondition entity = ruleConditionConverter.toEntity(dto);
		ruleConditionService.save(entity);
		return BaseResponse.ok(ruleConditionConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<RuleConditionDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody RuleConditionDTO dto) {
		requireConditionOwned(userId, id);
		requireRuleOwned(userId, dto.getRuleId());
		dto.setId(id);
		RuleCondition entity = ruleConditionConverter.toEntity(dto);
		ruleConditionService.updateById(entity);
		return BaseResponse.ok(ruleConditionConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireConditionOwned(userId, id);
		ruleConditionService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Rule requireRuleOwned(Long userId, Long ruleId) {
		Rule rule = ruleService.getById(ruleId);
		if (rule == null || !rule.getUserId().equals(userId)) {
			throw new BusinessException("RULE_NOT_FOUND", "Rule not found: " + ruleId);
		}
		return rule;
	}

	private RuleCondition requireConditionOwned(Long userId, Long id) {
		RuleCondition condition = ruleConditionService.getById(id);
		if (condition == null) {
			throw new BusinessException("RULE_CONDITION_NOT_FOUND", "Rule condition not found: " + id);
		}
		requireRuleOwned(userId, condition.getRuleId());
		return condition;
	}
}
