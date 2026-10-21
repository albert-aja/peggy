package com.peggy.business.budget.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.budget.converter.BudgetConverter;
import com.peggy.business.budget.dto.BudgetDTO;
import com.peggy.business.budget.entity.Budget;
import com.peggy.business.budget.service.BudgetService;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.Builder;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Budget endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/budgets")
@RequiredArgsConstructor
public class BudgetController {

	private final BudgetService budgetService;
	private final BudgetConverter budgetConverter;
	private final TransactionService transactionService;

	@GetMapping
	public BaseResponse<List<BudgetDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(budgetService.listByUserId(userId).stream().map(budgetConverter::toDto).toList());
	}

	@GetMapping("/progress")
	public BaseResponse<List<BudgetProgressDTO>> getProgress(@RequestHeader("X-User-Id") Long userId) {
		List<Budget> budgets = budgetService.listByUserId(userId);
		List<BudgetProgressDTO> progressList = new ArrayList<>();

		LocalDateTime now = LocalDateTime.now();
		LocalDateTime startOfMonth = now.withDayOfMonth(1).withHour(0).withMinute(0).withSecond(0);

		for (Budget b : budgets) {
			BigDecimal limit = b.getAmount() != null ? b.getAmount() : BigDecimal.ZERO;
			BigDecimal spent = BigDecimal.ZERO;

			LambdaQueryWrapper<Transaction> txQuery = new LambdaQueryWrapper<Transaction>()
					.eq(Transaction::getUserId, userId)
					.eq(Transaction::getType, "expense")
					.ge(Transaction::getTransactionTime, startOfMonth);

			if (b.getCategoryId() != null) {
				txQuery.eq(Transaction::getCategoryId, b.getCategoryId());
			}

			List<Transaction> txList = transactionService.list(txQuery);
			for (Transaction tx : txList) {
				if (tx.getAmount() != null) {
					spent = spent.add(tx.getAmount());
				}
			}

			BigDecimal remaining = limit.subtract(spent);
			double percentage = limit.compareTo(BigDecimal.ZERO) > 0
					? spent.divide(limit, 4, RoundingMode.HALF_UP).doubleValue() * 100.0
					: 0.0;

			progressList.add(BudgetProgressDTO.builder()
					.budgetId(b.getId())
					.categoryId(b.getCategoryId())
					.budgetLimit(limit)
					.spent(spent)
					.remaining(remaining)
					.percentageUsed(Math.min(100.0, percentage))
					.isOverBudget(spent.compareTo(limit) > 0)
					.build());
		}

		return BaseResponse.ok(progressList);
	}

	@GetMapping("/{id}")
	public BaseResponse<BudgetDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(budgetConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<BudgetDTO> create(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody BudgetDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		Budget entity = budgetConverter.toEntity(dto);
		budgetService.save(entity);
		return BaseResponse.ok(budgetConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<BudgetDTO> update(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody BudgetDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		Budget entity = budgetConverter.toEntity(dto);
		budgetService.updateById(entity);
		return BaseResponse.ok(budgetConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		budgetService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Budget requireOwned(Long userId, Long id) {
		Budget entity = budgetService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("BUDGET_NOT_FOUND", "Budget not found: " + id);
		}
		return entity;
	}

	@Data
	@Builder
	public static class BudgetProgressDTO {
		private Long budgetId;
		private Long categoryId;
		private BigDecimal budgetLimit;
		private BigDecimal spent;
		private BigDecimal remaining;
		private double percentageUsed;
		private boolean isOverBudget;
	}
}
