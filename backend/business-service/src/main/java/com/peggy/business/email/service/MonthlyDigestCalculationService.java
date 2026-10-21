package com.peggy.business.email.service;

import com.peggy.business.email.dto.MonthlyDigestDTO;

import java.time.YearMonth;

public interface MonthlyDigestCalculationService {

	/**
	 * Compute monthly financial insight digest metrics and rendered templates for a user.
	 *
	 * @param userId      User ID
	 * @param targetMonth Target YearMonth (defaults to previous month if null)
	 * @return Fully computed MonthlyDigestDTO
	 */
	MonthlyDigestDTO calculateMonthlyDigest(Long userId, YearMonth targetMonth);
}
