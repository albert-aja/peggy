package com.peggy.business.historicalbalance.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.historicalbalance.dto.OpeningBalanceDTO;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;

import java.time.LocalDate;
import java.util.Optional;

/**
 * Service managing pocket opening balances.
 */
public interface PocketOpeningBalanceService extends IService<PocketOpeningBalance> {

	/**
	 * Finds the latest valid opening balance for a pocket on or before the specified date.
	 */
	Optional<PocketOpeningBalance> findValidOpeningBalance(Long pocketId, LocalDate date);

	/**
	 * Retrieves the active opening balance for a pocket.
	 */
	OpeningBalanceDTO getOpeningBalance(Long userId, Long pocketId);

	/**
	 * Sets or updates the opening balance for a pocket, adjusting the current balance and invalidating historical snapshots.
	 */
	OpeningBalanceDTO setOpeningBalance(Long userId, Long pocketId, OpeningBalanceDTO dto);
}
