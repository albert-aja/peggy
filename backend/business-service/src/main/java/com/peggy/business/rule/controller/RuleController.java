package com.peggy.business.rule.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.rule.converter.RuleConverter;
import com.peggy.business.rule.dto.RuleDTO;
import com.peggy.business.rule.entity.Rule;
import com.peggy.business.rule.service.RuleService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Rule endpoints, scoped to caller identified by trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/rules")
@RequiredArgsConstructor
public class RuleController {

	private final RuleService ruleService;
	private final RuleConverter ruleConverter;

	@GetMapping
	public BaseResponse<List<RuleDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		List<Rule> list = ruleService.listByUserId(userId);
		return BaseResponse.ok(list.stream().map(ruleConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<RuleDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(ruleConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<RuleDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody RuleDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		Rule entity = ruleConverter.toEntity(dto);
		ruleService.save(entity);
		return BaseResponse.ok(ruleConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<RuleDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody RuleDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		Rule entity = ruleConverter.toEntity(dto);
		ruleService.updateById(entity);
		return BaseResponse.ok(ruleConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		ruleService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Rule requireOwned(Long userId, Long id) {
		Rule entity = ruleService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("RULE_NOT_FOUND", "Rule not found: " + id);
		}
		return entity;
	}
}
