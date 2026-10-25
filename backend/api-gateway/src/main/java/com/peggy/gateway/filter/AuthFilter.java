package com.peggy.gateway.filter;

import com.peggy.gateway.infrastructure.cache.RedisService;
import com.peggy.gateway.security.JwtUtil;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import lombok.RequiredArgsConstructor;
import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.cloud.gateway.filter.GlobalFilter;
import org.springframework.core.Ordered;
import org.springframework.http.HttpStatus;
import org.springframework.http.server.reactive.ServerHttpRequest;
import org.springframework.http.server.reactive.ServerHttpResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ServerWebExchange;
import reactor.core.publisher.Mono;

import java.util.Set;

/**
 * Validates the {@code Authorization: Bearer <token>} header for every request
 * except the public auth endpoints, checks the Redis token blacklist & revocation store,
 * then forwards the caller identity to downstream services via trusted {@code X-User-Id}
 * / {@code X-User-Role} headers.
 */
@Component
@RequiredArgsConstructor
public class AuthFilter implements GlobalFilter, Ordered {

	private static final String BEARER_PREFIX = "Bearer ";
	private static final String USER_ID_HEADER = "X-User-Id";
	private static final String USER_ROLE_HEADER = "X-User-Role";
	private static final String DEVICE_ID_HEADER = "X-Device-Id";

	private static final Set<String> PUBLIC_PATHS = Set.of(
			"/api/auth/register", "/api/auth/login", "/api/auth/logout",
			"/api/auth/admin/login", "/api/auth/admin/logout",
			"/api/currency/rates",
			"/api/v1/gateway/maintenance/status");


	private final JwtUtil jwtUtil;
	private final RedisService redisService;

	@Override
	public Mono<Void> filter(ServerWebExchange exchange, GatewayFilterChain chain) {
		String path = exchange.getRequest().getURI().getPath();
		if (PUBLIC_PATHS.contains(path)) {
			return chain.filter(exchange);
		}

		String header = exchange.getRequest().getHeaders().getFirst(org.springframework.http.HttpHeaders.AUTHORIZATION);
		if (header == null || !header.startsWith(BEARER_PREFIX)) {
			return unauthorized(exchange);
		}

		String token = header.substring(BEARER_PREFIX.length()).trim();

		// Redis Token Blacklist Check (revoked on logout or admin ban)
		if (redisService.isTokenBlacklisted(token)) {
			return unauthorized(exchange);
		}

		Claims claims;
		try {
			claims = jwtUtil.parseClaims(token);
		} catch (JwtException | IllegalArgumentException e) {
			return unauthorized(exchange);
		}

		// Check if entire user session was revoked
		if (claims.getSubject() != null) {
			try {
				Long userId = Long.valueOf(claims.getSubject());
				if (redisService.isUserRevoked(userId)) {
					return unauthorized(exchange);
				}
				String deviceId = exchange.getRequest().getHeaders().getFirst(DEVICE_ID_HEADER);
				if (deviceId != null && !deviceId.isBlank()) {
					Long revokedAt = redisService.getDeviceRevokedAt(userId, deviceId);
					if (revokedAt != null) {
						java.util.Date iat = claims.getIssuedAt();
						if (iat == null || iat.getTime() <= revokedAt) {
							return unauthorized(exchange);
						}
					}
				}
			} catch (NumberFormatException ignored) {
			}
		}

		Object role = claims.get("role");
		ServerHttpRequest mutatedRequest = exchange.getRequest().mutate()
				.headers(httpHeaders -> {
					httpHeaders.remove(USER_ID_HEADER);
					httpHeaders.remove(USER_ROLE_HEADER);
					httpHeaders.set(USER_ID_HEADER, claims.getSubject());
					if (role != null) {
						httpHeaders.set(USER_ROLE_HEADER, String.valueOf(role));
					}
				})
				.build();

		return chain.filter(exchange.mutate().request(mutatedRequest).build());
	}

	private Mono<Void> unauthorized(ServerWebExchange exchange) {
		ServerHttpResponse response = exchange.getResponse();
		response.setStatusCode(HttpStatus.UNAUTHORIZED);
		return response.setComplete();
	}

	@Override
	public int getOrder() {
		return -1;
	}
}
