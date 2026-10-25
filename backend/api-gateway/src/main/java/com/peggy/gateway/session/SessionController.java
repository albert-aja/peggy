package com.peggy.gateway.session;

import com.peggy.gateway.infrastructure.cache.RedisService;
import com.peggy.gateway.security.JwtUtil;
import com.peggy.shared.dto.BaseResponse;
import io.jsonwebtoken.Claims;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.server.reactive.ServerHttpRequest;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Multi-device session manager API. Served by the gateway itself (not proxied) since it owns
 * the Redis revocation store.
 */
@RestController
@RequestMapping("/api/security/sessions")
public class SessionController {

	private static final String BEARER_PREFIX = "Bearer ";

	private final JwtUtil jwtUtil;
	private final RedisService redisService;
	private final DeviceSessionService sessions;

	public SessionController(JwtUtil jwtUtil, RedisService redisService, DeviceSessionService sessions) {
		this.jwtUtil = jwtUtil;
		this.redisService = redisService;
		this.sessions = sessions;
	}

	public record RegisterRequest(String deviceId, String deviceName, String platform) {
	}

	@PostMapping
	public ResponseEntity<BaseResponse<DeviceSessionService.SessionView>> register(
			@RequestHeader(value = "Authorization", required = false) String auth,
			@RequestBody RegisterRequest body,
			ServerHttpRequest request) {
		Claims claims = authenticate(auth);
		Long userId = userId(claims);
		if (userId == null || body == null || body.deviceId() == null || body.deviceId().isBlank()) {
			return fail(userId == null ? HttpStatus.UNAUTHORIZED : HttpStatus.BAD_REQUEST, "Invalid request");
		}
		DeviceSessionService.SessionView view = sessions.register(
				userId, body.deviceId(), body.deviceName(), body.platform(),
				clientIp(request), issuedAt(claims), System.currentTimeMillis());
		if (view == null) {
			return fail(HttpStatus.UNAUTHORIZED, "This device session was revoked. Please sign in again.");
		}
		return ResponseEntity.ok(BaseResponse.ok(view));
	}

	@GetMapping
	public ResponseEntity<BaseResponse<List<DeviceSessionService.SessionView>>> list(
			@RequestHeader(value = "Authorization", required = false) String auth,
			@RequestHeader(value = "X-Device-Id", required = false) String deviceId) {
		Long userId = userId(authenticate(auth));
		if (userId == null) {
			return fail(HttpStatus.UNAUTHORIZED, "Unauthorized");
		}
		return ResponseEntity.ok(BaseResponse.ok(sessions.list(userId, deviceId)));
	}

	@DeleteMapping("/{deviceId}")
	public ResponseEntity<BaseResponse<Void>> revoke(
			@RequestHeader(value = "Authorization", required = false) String auth,
			@PathVariable String deviceId) {
		Long userId = userId(authenticate(auth));
		if (userId == null) {
			return fail(HttpStatus.UNAUTHORIZED, "Unauthorized");
		}
		sessions.revoke(userId, deviceId, System.currentTimeMillis());
		return ResponseEntity.ok(BaseResponse.ok(null));
	}

	@DeleteMapping
	public ResponseEntity<BaseResponse<Map<String, Integer>>> revokeOthers(
			@RequestHeader(value = "Authorization", required = false) String auth,
			@RequestHeader(value = "X-Device-Id", required = false) String deviceId) {
		Long userId = userId(authenticate(auth));
		if (userId == null) {
			return fail(HttpStatus.UNAUTHORIZED, "Unauthorized");
		}
		int revoked = sessions.revokeOthers(userId, deviceId, System.currentTimeMillis());
		return ResponseEntity.ok(BaseResponse.ok(Map.of("revoked", revoked)));
	}

	private Claims authenticate(String header) {
		if (header == null || !header.startsWith(BEARER_PREFIX)) {
			return null;
		}
		String token = header.substring(BEARER_PREFIX.length()).trim();
		if (redisService.isTokenBlacklisted(token)) {
			return null;
		}
		try {
			Claims claims = jwtUtil.parseClaims(token);
			Long userId = userId(claims);
			if (userId != null && redisService.isUserRevoked(userId)) {
				return null;
			}
			return claims;
		} catch (Exception e) {
			return null;
		}
	}

	private static Long userId(Claims claims) {
		if (claims == null || claims.getSubject() == null) {
			return null;
		}
		try {
			return Long.valueOf(claims.getSubject());
		} catch (NumberFormatException e) {
			return null;
		}
	}

	private static Long issuedAt(Claims claims) {
		return claims.getIssuedAt() == null ? null : claims.getIssuedAt().getTime();
	}

	private static String clientIp(ServerHttpRequest request) {
		String forwarded = request.getHeaders().getFirst("X-Forwarded-For");
		if (forwarded != null && !forwarded.isBlank()) {
			return forwarded.split(",")[0].trim();
		}
		return request.getRemoteAddress() != null && request.getRemoteAddress().getAddress() != null
				? request.getRemoteAddress().getAddress().getHostAddress()
				: "";
	}

	private static <T> ResponseEntity<BaseResponse<T>> fail(HttpStatus status, String message) {
		return ResponseEntity.status(status).body(BaseResponse.error(message));
	}
}
