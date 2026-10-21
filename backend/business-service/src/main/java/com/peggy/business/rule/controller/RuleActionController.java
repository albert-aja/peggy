package com.peggy.business.rule.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.rule.converter.RuleActionConverter;
import com.peggy.business.rule.dto.RuleActionDTO;
import com.peggy.business.rule.entity.Rule;
import com.peggy.business.rule.entity.RuleAction;
import com.peggy.business.rule.service.RuleActionService;
import com.peggy.business.rule.service.RuleService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Rule action endpoints, scoped by checking rule ownership via trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/rule-actions")
@RequiredArgsConstructor
public class RuleActionController {

	private final RuleActionService ruleActionService;
	private final RuleService ruleService;
	private final RuleActionConverter ruleActionConverter;

	@GetMapping
	public BaseResponse<List<RuleActionDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam Long ruleId) {
		requireRuleOwned(userId, ruleId);
		List<RuleAction> list = ruleActionService.listByRuleId(ruleId);
		return BaseResponse.ok(list.stream().map(ruleActionConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<RuleActionDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		RuleAction action = requireActionOwned(userId, id);
		return BaseResponse.ok(ruleActionConverter.toDto(action));
	}

	@PostMapping
	public BaseResponse<RuleActionDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody RuleActionDTO dto) {
		requireRuleOwned(userId, dto.getRuleId());
		dto.setId(null);
		RuleAction entity = ruleActionConverter.toEntity(dto);
		ruleActionService.save(entity);
		return BaseResponse.ok(ruleActionConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<RuleActionDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody RuleActionDTO dto) {
		requireActionOwned(userId, id);
		requireRuleOwned(userId, dto.getRuleId());
		dto.setId(id);
		RuleAction entity = ruleActionConverter.toEntity(dto);
		ruleActionService.updateById(entity);
		return BaseResponse.ok(ruleActionConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireActionOwned(userId, id);
		ruleActionService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Rule requireRuleOwned(Long userId, Long ruleId) {
		Rule rule = ruleService.getById(ruleId);
		if (rule == null || !rule.getUserId().equals(userId)) {
			throw new BusinessException("RULE_NOT_FOUND", "Rule not found: " + ruleId);
		}
		return rule;
	}

	private RuleAction requireActionOwned(Long userId, Long id) {
		RuleAction action = ruleActionService.getById(id);
		if (action == null) {
			throw new BusinessException("RULE_ACTION_NOT_FOUND", "Rule action not found: " + id);
		}
		requireRuleOwned(userId, action.getRuleId());
		return action;
	}
}
