package com.peggy.business.historicalbalance.controller;

import com.peggy.business.historicalbalance.dto.CombinedHistoricalBalanceDTO;
import com.peggy.business.historicalbalance.dto.HistoricalBalanceSeriesResponseDTO;
import com.peggy.business.historicalbalance.service.HistoricalBalanceService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;

/**
 * REST controller for multi-pocket combined cash balance queries, historical trajectory series, and comparisons.
 */
@RestController
@RequestMapping({"/api/v1/balances", "/api/balances"})
@RequiredArgsConstructor
public class HistoricalBalanceController {

	private final HistoricalBalanceService historicalBalanceService;

	@GetMapping("/historical")
	public BaseResponse<CombinedHistoricalBalanceDTO> getCombinedHistoricalBalance(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
		CombinedHistoricalBalanceDTO dto = historicalBalanceService.getCombinedHistoricalBalance(userId, date);
		return BaseResponse.ok(dto);
	}

	@GetMapping("/history")
	public BaseResponse<HistoricalBalanceSeriesResponseDTO> getCombinedHistoricalSeries(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
			@RequestParam(defaultValue = "day") String interval) {
		HistoricalBalanceSeriesResponseDTO response = historicalBalanceService.getCombinedHistoricalSeries(
				userId, from, to, interval);
		return BaseResponse.ok(response);
	}
}
