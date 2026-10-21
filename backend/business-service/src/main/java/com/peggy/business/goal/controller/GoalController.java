package com.peggy.business.goal.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.goal.converter.GoalConverter;
import com.peggy.business.goal.dto.GoalDTO;
import com.peggy.business.goal.entity.Goal;
import com.peggy.business.goal.service.GoalService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.Builder;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;

/**
 * Goal endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/goals")
@RequiredArgsConstructor
public class GoalController {

	private final GoalService goalService;
	private final GoalConverter goalConverter;

	@GetMapping
	public BaseResponse<List<GoalDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(goalService.listByUserId(userId).stream().map(goalConverter::toDto).toList());
	}

	@GetMapping("/progress")
	public BaseResponse<List<GoalProgressDTO>> getProgress(@RequestHeader("X-User-Id") Long userId) {
		List<Goal> goals = goalService.listByUserId(userId);
		List<GoalProgressDTO> progressList = new ArrayList<>();

		for (Goal g : goals) {
			BigDecimal target = g.getTargetAmount() != null ? g.getTargetAmount() : BigDecimal.ZERO;
			BigDecimal current = g.getCurrentAmount() != null ? g.getCurrentAmount() : BigDecimal.ZERO;

			double pct = target.compareTo(BigDecimal.ZERO) > 0
					? current.divide(target, 4, RoundingMode.HALF_UP).doubleValue() * 100.0
					: 0.0;

			progressList.add(GoalProgressDTO.builder()
					.goalId(g.getId())
					.name(g.getName())
					.targetAmount(target)
					.currentAmount(current)
					.remainingAmount(target.subtract(current).max(BigDecimal.ZERO))
					.percentageCompleted(Math.min(100.0, pct))
					.isCompleted(current.compareTo(target) >= 0)
					.targetDate(g.getTargetDate())
					.build());
		}

		return BaseResponse.ok(progressList);
	}

	@GetMapping("/{id}")
	public BaseResponse<GoalDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(goalConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<GoalDTO> create(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody GoalDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		if (dto.getCurrentAmount() == null) {
			dto.setCurrentAmount(BigDecimal.ZERO);
		}
		Goal entity = goalConverter.toEntity(dto);
		goalService.save(entity);
		return BaseResponse.ok(goalConverter.toDto(entity));
	}

	@PostMapping("/{id}/deposit")
	public BaseResponse<GoalProgressDTO> deposit(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@RequestBody DepositRequest request) {
		if (request.getAmount() == null || request.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
			throw new BusinessException("INVALID_AMOUNT", "Deposit amount must be greater than zero");
		}
		Goal goal = requireOwned(userId, id);
		BigDecimal current = goal.getCurrentAmount() != null ? goal.getCurrentAmount() : BigDecimal.ZERO;
		goal.setCurrentAmount(current.add(request.getAmount()));
		goalService.updateById(goal);

		BigDecimal target = goal.getTargetAmount() != null ? goal.getTargetAmount() : BigDecimal.ZERO;
		double pct = target.compareTo(BigDecimal.ZERO) > 0
				? goal.getCurrentAmount().divide(target, 4, RoundingMode.HALF_UP).doubleValue() * 100.0
				: 0.0;

		return BaseResponse.ok(GoalProgressDTO.builder()
				.goalId(goal.getId())
				.name(goal.getName())
				.targetAmount(target)
				.currentAmount(goal.getCurrentAmount())
				.remainingAmount(target.subtract(goal.getCurrentAmount()).max(BigDecimal.ZERO))
				.percentageCompleted(Math.min(100.0, pct))
				.isCompleted(goal.getCurrentAmount().compareTo(target) >= 0)
				.targetDate(goal.getTargetDate())
				.build());
	}

	@PutMapping("/{id}")
	public BaseResponse<GoalDTO> update(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody GoalDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		Goal entity = goalConverter.toEntity(dto);
		goalService.updateById(entity);
		return BaseResponse.ok(goalConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		goalService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Goal requireOwned(Long userId, Long id) {
		Goal entity = goalService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("GOAL_NOT_FOUND", "Goal not found: " + id);
		}
		return entity;
	}

	@Data
	public static class DepositRequest {
		private BigDecimal amount;
	}

	@Data
	@Builder
	public static class GoalProgressDTO {
		private Long goalId;
		private String name;
		private BigDecimal targetAmount;
		private BigDecimal currentAmount;
		private BigDecimal remainingAmount;
		private double percentageCompleted;
		private boolean isCompleted;
		private java.time.LocalDateTime targetDate;
	}
}
