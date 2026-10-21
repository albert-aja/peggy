package com.peggy.business.historicalbalance.controller;

import com.peggy.business.historicalbalance.dto.*;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.HistoricalBalanceService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.Map;

/**
 * REST controller for single-pocket historical balances, series, comparisons, and snapshot rebuilds.
 */
@RestController
@RequestMapping({"/api/v1/pockets/{pocketId}/balances", "/api/pockets/{pocketId}/balances"})
@RequiredArgsConstructor
public class PocketHistoricalBalanceController {

	private final HistoricalBalanceService historicalBalanceService;
	private final BalanceSnapshotService snapshotService;

	@GetMapping("/historical")
	public BaseResponse<HistoricalBalanceDTO> getHistoricalBalance(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
		HistoricalBalanceDTO dto = historicalBalanceService.getHistoricalBalance(userId, pocketId, date);
		return BaseResponse.ok(dto);
	}

	@GetMapping("/history")
	public BaseResponse<HistoricalBalanceSeriesResponseDTO> getHistoricalSeries(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
			@RequestParam(defaultValue = "day") String interval) {
		HistoricalBalanceSeriesResponseDTO response = historicalBalanceService.getHistoricalSeries(
				userId, pocketId, from, to, interval);
		return BaseResponse.ok(response);
	}

	@GetMapping("/compare")
	public BaseResponse<BalanceComparisonDTO> compareBalances(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
			@RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
		BalanceComparisonDTO comparison = historicalBalanceService.compareBalances(userId, pocketId, from, to);
		return BaseResponse.ok(comparison);
	}

	@GetMapping("/reconstruction-status")
	public BaseResponse<Map<String, Object>> getReconstructionStatus(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId) {
		boolean isPending = snapshotService.hasPendingReconstruction(pocketId);
		return BaseResponse.ok(Map.of(
				"pocketId", pocketId,
				"reconstructionPending", isPending
		));
	}

	@PostMapping("/rebuild")
	public BaseResponse<HistoricalBalanceJobDTO> triggerRebuild(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@RequestBody(required = false) RebuildSnapshotsRequestDTO request) {
		LocalDate fromDate = request != null ? request.getFromDate() : null;
		LocalDate toDate = request != null ? request.getToDate() : null;
		HistoricalBalanceJobDTO job = snapshotService.triggerRebuild(userId, pocketId, fromDate, toDate);
		return BaseResponse.ok(job);
	}
}
