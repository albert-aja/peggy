package com.peggy.business.historicalbalance.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.historicalbalance.converter.HistoricalBalanceConverter;
import com.peggy.business.historicalbalance.dto.OpeningBalanceDTO;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import com.peggy.business.historicalbalance.mapper.PocketOpeningBalanceMapper;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.PocketOpeningBalanceService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Optional;

/**
 * Implementation of {@link PocketOpeningBalanceService}.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PocketOpeningBalanceServiceImpl extends ServiceImpl<PocketOpeningBalanceMapper, PocketOpeningBalance>
		implements PocketOpeningBalanceService {

	private final PocketService pocketService;
	private final HistoricalBalanceConverter converter;

	@Lazy
	private final BalanceSnapshotService balanceSnapshotService;

	@Override
	public Optional<PocketOpeningBalance> findValidOpeningBalance(Long pocketId, LocalDate date) {
		if (pocketId == null || date == null) {
			return Optional.empty();
		}
		com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<PocketOpeningBalance> query =
				new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<>();
		query.eq(PocketOpeningBalance::getPocketId, pocketId)
				.le(PocketOpeningBalance::getEffectiveDate, date)
				.orderByDesc(PocketOpeningBalance::getEffectiveDate)
				.last("LIMIT 1");
		PocketOpeningBalance record = baseMapper.selectOne(query);
		return Optional.ofNullable(record);
	}

	@Override
	public OpeningBalanceDTO getOpeningBalance(Long userId, Long pocketId) {
		validatePocketOwned(userId, pocketId);
		com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<PocketOpeningBalance> query =
				new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<>();
		query.eq(PocketOpeningBalance::getPocketId, pocketId)
				.orderByDesc(PocketOpeningBalance::getEffectiveDate)
				.last("LIMIT 1");
		PocketOpeningBalance record = baseMapper.selectOne(query);
		return record != null ? converter.toDto(record) : null;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public OpeningBalanceDTO setOpeningBalance(Long userId, Long pocketId, OpeningBalanceDTO dto) {
		Pocket pocket = validatePocketOwned(userId, pocketId);

		if (dto.getAmount() == null) {
			throw new BusinessException("AMOUNT_REQUIRED", "Opening balance amount is required");
		}
		if (dto.getEffectiveDate() == null) {
			throw new BusinessException("DATE_REQUIRED", "Effective date is required");
		}

		String currency = dto.getCurrency() != null && !dto.getCurrency().isBlank()
				? dto.getCurrency()
				: (pocket.getCurrency() != null ? pocket.getCurrency() : "IDR");

		com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<PocketOpeningBalance> query =
				new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<>();
		query.eq(PocketOpeningBalance::getPocketId, pocketId)
				.last("LIMIT 1");
		PocketOpeningBalance existing = baseMapper.selectOne(query);

		if (existing != null) {
			// Controlled correction of existing opening balance
			BigDecimal delta = dto.getAmount().subtract(existing.getAmount() != null ? existing.getAmount() : BigDecimal.ZERO);
			LocalDate earliestDate = dto.getEffectiveDate().isBefore(existing.getEffectiveDate())
					? dto.getEffectiveDate()
					: existing.getEffectiveDate();

			existing.setAmount(dto.getAmount());
			existing.setEffectiveDate(dto.getEffectiveDate());
			existing.setCurrency(currency);
			existing.setNotes(dto.getNotes());
			updateById(existing);

			if (delta.compareTo(BigDecimal.ZERO) != 0) {
				pocketService.adjustBalance(pocketId, delta);
			}

			// Invalidate affected historical snapshots and queue rebuild
			balanceSnapshotService.invalidateSnapshots(pocketId, earliestDate);
			balanceSnapshotService.triggerRebuild(userId, pocketId, earliestDate, LocalDate.now());

			return converter.toDto(existing);
		} else {
			// First-time opening balance initialization
			PocketOpeningBalance entity = new PocketOpeningBalance();
			entity.setUserId(userId);
			entity.setPocketId(pocketId);
			entity.setAmount(dto.getAmount());
			entity.setCurrency(currency);
			entity.setEffectiveDate(dto.getEffectiveDate());
			entity.setNotes(dto.getNotes());
			save(entity);

			// Adjust current balance
			if (dto.getAmount().compareTo(BigDecimal.ZERO) != 0) {
				pocketService.adjustBalance(pocketId, dto.getAmount());
			}

			balanceSnapshotService.invalidateSnapshots(pocketId, dto.getEffectiveDate());
			balanceSnapshotService.triggerRebuild(userId, pocketId, dto.getEffectiveDate(), LocalDate.now());

			return converter.toDto(entity);
		}
	}

	private Pocket validatePocketOwned(Long userId, Long pocketId) {
		if (pocketId == null) {
			throw new BusinessException("POCKET_REQUIRED", "Pocket ID is required");
		}
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + pocketId);
		}
		return pocket;
	}
}
