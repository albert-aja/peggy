package com.peggy.business.availability.service.impl;

import com.peggy.business.allocation.entity.Allocation;
import com.peggy.business.allocation.service.AllocationService;
import com.peggy.business.availability.dto.AffordabilityCheckRequestDTO;
import com.peggy.business.availability.dto.AffordabilityCheckResponseDTO;
import com.peggy.business.availability.dto.AvailabilityDeductionItemDTO;
import com.peggy.business.availability.dto.MoneyAvailabilityDTO;
import com.peggy.business.availability.service.MoneyAvailabilityService;
import com.peggy.business.goal.entity.Goal;
import com.peggy.business.goal.service.GoalService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.recurring.entity.RecurringRule;
import com.peggy.business.recurring.service.RecurringRuleService;
import com.peggy.business.subpocket.entity.Subpocket;
import com.peggy.business.subpocket.service.SubpocketService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class MoneyAvailabilityServiceImpl implements MoneyAvailabilityService {

	private final PocketService pocketService;
	private final SubpocketService subpocketService;
	private final AllocationService allocationService;
	private final RecurringRuleService recurringRuleService;
	private final GoalService goalService;

	@Override
	public MoneyAvailabilityDTO calculateAvailability(Long userId, Integer horizonDays) {
		int effectiveHorizon = (horizonDays != null && horizonDays > 0) ? horizonDays : 30;

		// 1. Retrieve all user pockets
		List<Pocket> pockets = pocketService.listByUserId(userId);

		BigDecimal totalEligibleCash = BigDecimal.ZERO;
		BigDecimal totalDebtObligations = BigDecimal.ZERO;
		List<AvailabilityDeductionItemDTO> deductions = new ArrayList<>();

		for (Pocket pocket : pockets) {
			BigDecimal balance = pocket.getBalance() != null ? pocket.getBalance() : BigDecimal.ZERO;
			if (balance.compareTo(BigDecimal.ZERO) > 0) {
				totalEligibleCash = totalEligibleCash.add(balance);
			} else if (balance.compareTo(BigDecimal.ZERO) < 0) {
				BigDecimal debt = balance.abs();
				totalDebtObligations = totalDebtObligations.add(debt);
				deductions.add(AvailabilityDeductionItemDTO.builder()
						.id("debt_" + pocket.getId())
						.title(pocket.getName() + " (Liability)")
						.type("DEBT")
						.grossAmount(debt)
						.coveredByEnvelopeAmount(BigDecimal.ZERO)
						.effectiveDeduction(debt)
						.pocketName(pocket.getName())
						.note("Negative pocket liability")
						.build());
			}
		}

		// 2. Identify Subpocket envelopes & Allocations
		BigDecimal totalReservedSavings = BigDecimal.ZERO;
		BigDecimal totalReservedBillEnvelopes = BigDecimal.ZERO;
		Map<String, BigDecimal> envelopesByCategory = new HashMap<>();

		for (Pocket pocket : pockets) {
			List<Subpocket> subpockets = subpocketService.listByPocketId(pocket.getId());
			for (Subpocket sub : subpockets) {
				List<Allocation> allocations = allocationService.listBySubpocketId(sub.getId());
				if (!allocations.isEmpty()) {
					for (Allocation alloc : allocations) {
						BigDecimal allocBal = alloc.getBalance() != null ? alloc.getBalance() : BigDecimal.ZERO;
						if (allocBal.compareTo(BigDecimal.ZERO) <= 0) continue;

						String type = alloc.getType() != null ? alloc.getType().toLowerCase() : "";
						String name = alloc.getName() != null ? alloc.getName() : "Allocation";

						if (isSavingsOrGoal(type, name)) {
							totalReservedSavings = totalReservedSavings.add(allocBal);
							deductions.add(AvailabilityDeductionItemDTO.builder()
									.id("alloc_savings_" + alloc.getId())
									.title(name)
									.type("SAVINGS")
									.grossAmount(allocBal)
									.coveredByEnvelopeAmount(BigDecimal.ZERO)
									.effectiveDeduction(allocBal)
									.pocketName(pocket.getName())
									.note("Locked in savings allocation")
									.build());
						} else {
							totalReservedBillEnvelopes = totalReservedBillEnvelopes.add(allocBal);
							String key = normalizeCategoryKey(name);
							envelopesByCategory.put(key, envelopesByCategory.getOrDefault(key, BigDecimal.ZERO).add(allocBal));
						}
					}
				} else {
					BigDecimal subBal = sub.getBalance() != null ? sub.getBalance() : BigDecimal.ZERO;
					BigDecimal locked = sub.getLockedAmount() != null ? sub.getLockedAmount() : BigDecimal.ZERO;
					BigDecimal effective = subBal.max(locked);
					if (effective.compareTo(BigDecimal.ZERO) <= 0) continue;

					String type = sub.getType() != null ? sub.getType().toLowerCase() : "";
					String label = sub.getLabel() != null ? sub.getLabel() : "Envelope";

					if (isSavingsOrGoal(type, label)) {
						totalReservedSavings = totalReservedSavings.add(effective);
						deductions.add(AvailabilityDeductionItemDTO.builder()
								.id("sub_savings_" + sub.getId())
								.title(label)
								.type("SAVINGS")
								.grossAmount(effective)
								.coveredByEnvelopeAmount(BigDecimal.ZERO)
								.effectiveDeduction(effective)
								.pocketName(pocket.getName())
								.note("Locked in savings envelope")
								.build());
					} else {
						totalReservedBillEnvelopes = totalReservedBillEnvelopes.add(effective);
						String key = normalizeCategoryKey(label);
						envelopesByCategory.put(key, envelopesByCategory.getOrDefault(key, BigDecimal.ZERO).add(effective));
					}
				}
			}
		}

		// 3. Upcoming Recurring Bills within horizon
		LocalDateTime now = LocalDateTime.now();
		LocalDateTime horizonEnd = now.plusDays(effectiveHorizon);
		List<RecurringRule> rules = recurringRuleService.listByUserId(userId);

		BigDecimal totalUpcomingBills = BigDecimal.ZERO;
		Map<String, BigDecimal> billsByCategory = new HashMap<>();

		for (RecurringRule rule : rules) {
			if (Boolean.TRUE.equals(rule.getIsActive())
					&& "expense".equalsIgnoreCase(rule.getType())
					&& rule.getNextExecutionAt() != null
					&& rule.getNextExecutionAt().isBefore(horizonEnd)) {

				BigDecimal ruleAmount = rule.getAmount() != null ? rule.getAmount() : BigDecimal.ZERO;
				totalUpcomingBills = totalUpcomingBills.add(ruleAmount);

				String categoryKey = normalizeCategoryKey(rule.getCategoryId() != null ? "category_" + rule.getCategoryId() : "recurring_bill");
				billsByCategory.put(categoryKey, billsByCategory.getOrDefault(categoryKey, BigDecimal.ZERO).add(ruleAmount));
			}
		}

		// 4. Reconcile overlapping envelope reservations with upcoming bills
		BigDecimal overlappingDeduplicationAmount = BigDecimal.ZERO;
		BigDecimal netCommittedBills = BigDecimal.ZERO;

		Set<String> allKeys = new HashSet<>();
		allKeys.addAll(billsByCategory.keySet());
		allKeys.addAll(envelopesByCategory.keySet());

		for (String key : allKeys) {
			BigDecimal bill = billsByCategory.getOrDefault(key, BigDecimal.ZERO);
			BigDecimal env = envelopesByCategory.getOrDefault(key, BigDecimal.ZERO);

			if (bill.compareTo(BigDecimal.ZERO) > 0 && env.compareTo(BigDecimal.ZERO) > 0) {
				BigDecimal overlap = bill.min(env);
				BigDecimal effectiveDed = bill.max(env);
				overlappingDeduplicationAmount = overlappingDeduplicationAmount.add(overlap);
				netCommittedBills = netCommittedBills.add(effectiveDed);

				deductions.add(AvailabilityDeductionItemDTO.builder()
						.id("reconciled_" + key)
						.title(capitalizeKey(key))
						.type("BILL")
						.grossAmount(bill)
						.coveredByEnvelopeAmount(env)
						.effectiveDeduction(effectiveDed)
						.note("Deduplicated: Rp " + overlap + " covered by envelope")
						.build());
			} else if (bill.compareTo(BigDecimal.ZERO) > 0) {
				netCommittedBills = netCommittedBills.add(bill);
				deductions.add(AvailabilityDeductionItemDTO.builder()
						.id("bill_" + key)
						.title(capitalizeKey(key))
						.type("BILL")
						.grossAmount(bill)
						.coveredByEnvelopeAmount(BigDecimal.ZERO)
						.effectiveDeduction(bill)
						.note("Upcoming scheduled bill")
						.build());
			} else if (env.compareTo(BigDecimal.ZERO) > 0) {
				netCommittedBills = netCommittedBills.add(env);
				deductions.add(AvailabilityDeductionItemDTO.builder()
						.id("env_" + key)
						.title(capitalizeKey(key))
						.type("BILL")
						.grossAmount(env)
						.coveredByEnvelopeAmount(env)
						.effectiveDeduction(env)
						.note("Committed bill envelope")
						.build());
			}
		}

		// 5. Final Safe-to-Spend Computation
		BigDecimal safeToSpend = totalEligibleCash
				.subtract(totalReservedSavings)
				.subtract(netCommittedBills)
				.subtract(totalDebtObligations);

		BigDecimal safeDailyRate = safeToSpend.compareTo(BigDecimal.ZERO) > 0
				? safeToSpend.divide(BigDecimal.valueOf(effectiveHorizon), 2, RoundingMode.HALF_UP)
				: BigDecimal.ZERO;

		return MoneyAvailabilityDTO.builder()
				.totalEligibleCash(totalEligibleCash)
				.totalReservedSavings(totalReservedSavings)
				.totalReservedBillEnvelopes(totalReservedBillEnvelopes)
				.totalUpcomingBills(totalUpcomingBills)
				.overlappingDeduplicationAmount(overlappingDeduplicationAmount)
				.netCommittedBills(netCommittedBills)
				.totalDebtObligations(totalDebtObligations)
				.safeToSpend(safeToSpend)
				.safeDailySpendRate(safeDailyRate)
				.daysInHorizon(effectiveHorizon)
				.deductions(deductions)
				.isNegativeRisk(safeToSpend.compareTo(BigDecimal.ZERO) < 0)
				.build();
	}

	@Override
	public AffordabilityCheckResponseDTO checkAffordability(Long userId, AffordabilityCheckRequestDTO request) {
		BigDecimal amount = request.getAmount() != null ? request.getAmount() : BigDecimal.ZERO;
		MoneyAvailabilityDTO summary = calculateAvailability(userId, 30);
		BigDecimal safeToSpend = summary.getSafeToSpend();
		BigDecimal remaining = safeToSpend.subtract(amount);

		List<String> warnings = new ArrayList<>();

		if (remaining.compareTo(BigDecimal.ZERO) >= 0) {
			return AffordabilityCheckResponseDTO.builder()
					.canAffordSafely(true)
					.requestedAmount(amount)
					.currentSafeToSpend(safeToSpend)
					.remainingSafeToSpend(remaining)
					.level("SAFE")
					.message("Safe to spend. Leaves Rp " + remaining + " remaining.")
					.warnings(warnings)
					.build();
		} else {
			BigDecimal deficit = remaining.abs();
			if (deficit.compareTo(summary.getTotalReservedSavings()) <= 0 && summary.getTotalReservedSavings().compareTo(BigDecimal.ZERO) > 0) {
				warnings.add("Dips into Rp " + deficit + " of your protected savings goals.");
				return AffordabilityCheckResponseDTO.builder()
						.canAffordSafely(false)
						.requestedAmount(amount)
						.currentSafeToSpend(safeToSpend)
						.remainingSafeToSpend(remaining)
						.level("CAUTION")
						.message("Caution: Will draw from protected savings reserves.")
						.warnings(warnings)
						.build();
			} else {
				BigDecimal billsImpacted = deficit.subtract(summary.getTotalReservedSavings());
				warnings.add("Threatens Rp " + billsImpacted + " reserved for upcoming scheduled bills!");
				return AffordabilityCheckResponseDTO.builder()
						.canAffordSafely(false)
						.requestedAmount(amount)
						.currentSafeToSpend(safeToSpend)
						.remainingSafeToSpend(remaining)
						.level("WARNING")
						.message("Warning: Exceeds safe liquidity! Risks bill default or overdraft.")
						.warnings(warnings)
						.build();
			}
		}
	}

	private boolean isSavingsOrGoal(String type, String name) {
		String lower = (type + " " + name).toLowerCase();
		return lower.contains("saving") || lower.contains("goal") || lower.contains("darurat")
				|| lower.contains("emergency") || lower.contains("target") || lower.contains("tabungan");
	}

	private String normalizeCategoryKey(String input) {
		String lower = input.toLowerCase().trim();
		if (lower.contains("listrik") || lower.contains("pln") || lower.contains("electr")) return "electricity";
		if (lower.contains("wifi") || lower.contains("internet") || lower.contains("indihome")) return "internet";
		if (lower.contains("rent") || lower.contains("sewa") || lower.contains("kost")) return "rent";
		if (lower.contains("air") || lower.contains("pdam")) return "water";
		if (lower.contains("bpjs") || lower.contains("insurance") || lower.contains("asuransi")) return "insurance";
		return lower.replaceAll("[^a-z0-9]", "_");
	}

	private String capitalizeKey(String key) {
		if (key == null || key.isEmpty()) return "";
		return key.substring(0, 1).toUpperCase() + key.substring(1).replace("_", " ");
	}
}
