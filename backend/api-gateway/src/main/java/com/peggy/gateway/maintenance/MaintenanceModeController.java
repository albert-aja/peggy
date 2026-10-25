package com.peggy.gateway.maintenance;

import com.peggy.gateway.infrastructure.cache.RedisService;
import com.peggy.gateway.security.JwtUtil;
import com.peggy.shared.dto.BaseResponse;
import io.jsonwebtoken.Claims;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * Controller providing public maintenance status endpoints and 1-tap administrative toggles.
 */
@RestController
@RequestMapping({
		"/api/v1/gateway/maintenance",
		"/api/admin/gateway/maintenance",
		"/api/v1/admin/gateway/maintenance"
})
public class MaintenanceModeController {

	private static final String BEARER_PREFIX = "Bearer ";

	private final MaintenanceModeService maintenanceModeService;
	private final JwtUtil jwtUtil;
	private final RedisService redisService;

	public MaintenanceModeController(MaintenanceModeService maintenanceModeService,
									 JwtUtil jwtUtil,
									 RedisService redisService) {
		this.maintenanceModeService = maintenanceModeService;
		this.jwtUtil = jwtUtil;
		this.redisService = redisService;
	}

	public record ToggleRequest(
			Boolean enabled,
			String bannerMessage,
			String title,
			Long estimatedEndTime
	) {}

	/**
	 * Public endpoint returning current maintenance state for mobile and web clients.
	 */
	@GetMapping("/status")
	public ResponseEntity<BaseResponse<MaintenanceState>> getPublicStatus() {
		return ResponseEntity.ok(BaseResponse.ok(maintenanceModeService.getState()));
	}

	/**
	 * Read current detailed maintenance mode settings (admin or diagnostics).
	 */
	@GetMapping
	public ResponseEntity<BaseResponse<MaintenanceState>> getSettings(
			@RequestHeader(value = "Authorization", required = false) String authHeader) {
		return ResponseEntity.ok(BaseResponse.ok(maintenanceModeService.getState()));
	}

	/**
	 * 1-Tap Toggle to place the mobile gateway in scheduled maintenance mode.
	 */
	@PostMapping("/toggle")
	public ResponseEntity<BaseResponse<MaintenanceState>> toggleMaintenance(
			@RequestHeader(value = "Authorization", required = false) String authHeader,
			@RequestBody(required = false) ToggleRequest request) {

		String adminUser = extractAdminUser(authHeader);

		MaintenanceState updated;
		if (request != null && request.enabled() != null) {
			MaintenanceState state = new MaintenanceState();
			state.setEnabled(request.enabled());
			state.setTitle(request.title());
			state.setBannerMessage(request.bannerMessage());
			state.setStartTime(request.enabled() ? System.currentTimeMillis() : null);
			state.setEstimatedEndTime(request.enabled() ? request.estimatedEndTime() : null);
			updated = maintenanceModeService.updateConfig(state, adminUser);
		} else {
			String banner = request != null ? request.bannerMessage() : null;
			String title = request != null ? request.title() : null;
			Long endTime = request != null ? request.estimatedEndTime() : null;
			updated = maintenanceModeService.toggle(adminUser, banner, title, endTime);
		}

		return ResponseEntity.ok(BaseResponse.ok(updated));
	}

	/**
	 * Update banner message or schedule without toggling active status.
	 */
	@PutMapping("/config")
	public ResponseEntity<BaseResponse<MaintenanceState>> updateConfig(
			@RequestHeader(value = "Authorization", required = false) String authHeader,
			@RequestBody MaintenanceState config) {

		String adminUser = extractAdminUser(authHeader);
		MaintenanceState updated = maintenanceModeService.updateConfig(config, adminUser);
		return ResponseEntity.ok(BaseResponse.ok(updated));
	}

	private String extractAdminUser(String header) {
		if (header != null && header.startsWith(BEARER_PREFIX)) {
			try {
				String token = header.substring(BEARER_PREFIX.length()).trim();
				if (!redisService.isTokenBlacklisted(token)) {
					Claims claims = jwtUtil.parseClaims(token);
					if (claims != null && claims.getSubject() != null) {
						return "Admin #" + claims.getSubject();
					}
				}
			} catch (Exception ignored) {
			}
		}
		return "ADMIN";
	}
}
