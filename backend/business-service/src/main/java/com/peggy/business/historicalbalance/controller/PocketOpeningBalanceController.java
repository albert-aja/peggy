package com.peggy.business.historicalbalance.controller;

import com.peggy.business.historicalbalance.dto.OpeningBalanceDTO;
import com.peggy.business.historicalbalance.service.PocketOpeningBalanceService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * REST controller for establishing and inspecting pocket opening balances.
 */
@RestController
@RequestMapping({"/api/v1/pockets/{pocketId}/opening-balance", "/api/pockets/{pocketId}/opening-balance"})
@RequiredArgsConstructor
public class PocketOpeningBalanceController {

	private final PocketOpeningBalanceService openingBalanceService;

	@GetMapping
	public BaseResponse<OpeningBalanceDTO> getOpeningBalance(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId) {
		OpeningBalanceDTO dto = openingBalanceService.getOpeningBalance(userId, pocketId);
		return BaseResponse.ok(dto);
	}

	@PostMapping
	public BaseResponse<OpeningBalanceDTO> setOpeningBalance(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@Valid @RequestBody OpeningBalanceDTO dto) {
		OpeningBalanceDTO saved = openingBalanceService.setOpeningBalance(userId, pocketId, dto);
		return BaseResponse.ok(saved);
	}
}
