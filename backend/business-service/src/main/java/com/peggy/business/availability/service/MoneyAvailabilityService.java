package com.peggy.business.availability.service;

import com.peggy.business.availability.dto.AffordabilityCheckRequestDTO;
import com.peggy.business.availability.dto.AffordabilityCheckResponseDTO;
import com.peggy.business.availability.dto.MoneyAvailabilityDTO;

public interface MoneyAvailabilityService {

	/**
	 * Computes overall Money Availability ("Safe to Spend") for the given user,
	 * taking into account liquid pockets, subpocket envelope allocations,
	 * recurring rules due in the lookahead horizon, and debt obligations,
	 * while rigorously deduplicating overlapping envelope reservations.
	 *
	 * @param userId      authenticated user ID
	 * @param horizonDays lookahead window in days (defaults to 30)
	 * @return calculated MoneyAvailabilityDTO
	 */
	MoneyAvailabilityDTO calculateAvailability(Long userId, Integer horizonDays);

	/**
	 * Checks whether an intended spending amount can safely be spent without
	 * endangering upcoming committed bills or dipping into protected savings.
	 *
	 * @param userId  authenticated user ID
	 * @param request intended purchase amount and target pocket
	 * @return AffordabilityCheckResponseDTO
	 */
	AffordabilityCheckResponseDTO checkAffordability(Long userId, AffordabilityCheckRequestDTO request);
}
