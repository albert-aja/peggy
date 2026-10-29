package com.peggy.base.auth.controller;

import com.peggy.base.auth.dto.AuthEphemeralGrantDTO;
import com.peggy.base.auth.dto.CreateEphemeralGrantRequest;
import com.peggy.base.auth.dto.EphemeralGrantsStatsDTO;
import com.peggy.base.auth.dto.RevokeEphemeralGrantRequest;
import com.peggy.base.auth.service.AuthEphemeralGrantService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * REST controller for Temporal Role Delegation & Ephemeral Grants.
 * Manages time-bound privilege elevation, TTL tracking, and early revocation.
 */
@RestController
@RequestMapping("/api/auth/ephemeral-grants")
@RequiredArgsConstructor
public class AuthEphemeralGrantController {

	private final AuthEphemeralGrantService ephemeralGrantService;

	@GetMapping
	public BaseResponse<List<AuthEphemeralGrantDTO>> list(
			@RequestParam(required = false, defaultValue = "ALL") String status,
			@RequestParam(required = false, defaultValue = "ALL") String grantType,
			@RequestParam(required = false) String search) {
		return BaseResponse.ok(ephemeralGrantService.listGrants(status, grantType, search));
	}

	@GetMapping("/stats")
	public BaseResponse<EphemeralGrantsStatsDTO> getStats() {
		return BaseResponse.ok(ephemeralGrantService.getStats());
	}

	@GetMapping("/{id}")
	public BaseResponse<AuthEphemeralGrantDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(ephemeralGrantService.getGrantById(id));
	}

	@PostMapping
	public BaseResponse<AuthEphemeralGrantDTO> create(@Valid @RequestBody CreateEphemeralGrantRequest request) {
		return BaseResponse.ok(ephemeralGrantService.createGrant(request));
	}

	@PostMapping("/{id}/revoke")
	public BaseResponse<AuthEphemeralGrantDTO> revoke(
			@PathVariable Long id,
			@Valid @RequestBody RevokeEphemeralGrantRequest request) {
		return BaseResponse.ok(ephemeralGrantService.revokeGrant(id, request));
	}

	@PostMapping("/reap")
	public BaseResponse<Map<String, Object>> reap() {
		int count = ephemeralGrantService.reapExpiredGrants();
		return BaseResponse.ok(Map.of(
				"reapedCount", count,
				"message", count > 0 ? "Reaped " + count + " expired grants" : "All active grants are within TTL"
		));
	}
}
