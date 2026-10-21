package com.peggy.business.historicalbalance.controller;

import com.peggy.business.historicalbalance.dto.AdminHistoricalBalanceOverviewDTO;
import com.peggy.business.historicalbalance.dto.HistoricalBalanceJobDTO;
import com.peggy.business.historicalbalance.dto.RebuildSnapshotsRequestDTO;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Admin controller for historical balance snapshot monitoring and manual rebuild operations.
 */
@RestController
@RequestMapping({"/api/v1/admin/historical-balances", "/api/admin/historical-balances"})
@RequiredArgsConstructor
public class AdminHistoricalBalanceController {

	private final BalanceSnapshotService snapshotService;

	@GetMapping("/overview")
	public BaseResponse<AdminHistoricalBalanceOverviewDTO> getOverview() {
		AdminHistoricalBalanceOverviewDTO overview = snapshotService.getAdminOverview();
		return BaseResponse.ok(overview);
	}

	@GetMapping("/jobs")
	public BaseResponse<List<HistoricalBalanceJobDTO>> listRecentJobs(
			@RequestParam(defaultValue = "30") int limit) {
		List<HistoricalBalanceJobDTO> jobs = snapshotService.listRecentJobs(limit);
		return BaseResponse.ok(jobs);
	}

	@PostMapping("/rebuild")
	public BaseResponse<HistoricalBalanceJobDTO> triggerRebuild(
			@RequestBody RebuildSnapshotsRequestDTO request) {
		if (request == null || request.getPocketId() == null) {
			return BaseResponse.error("Pocket ID is required for rebuilding snapshots");
		}
		HistoricalBalanceJobDTO job = snapshotService.triggerRebuild(
				null, request.getPocketId(), request.getFromDate(), request.getToDate());
		return BaseResponse.ok(job);
	}
}
