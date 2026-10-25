package com.peggy.gateway.filter;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.gateway.maintenance.MaintenanceModeService;
import com.peggy.gateway.maintenance.MaintenanceState;
import com.peggy.gateway.security.JwtUtil;
import io.jsonwebtoken.Claims;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.cloud.gateway.filter.GlobalFilter;
import org.springframework.core.Ordered;
import org.springframework.core.io.buffer.DataBuffer;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.server.reactive.ServerHttpResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ServerWebExchange;
import reactor.core.publisher.Mono;

import java.nio.charset.StandardCharsets;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Global reactive filter that intercepts mobile gateway traffic when scheduled maintenance mode is active.
 * Bypasses admin endpoints and administrative credentials, returning HTTP 503 (Service Unavailable)
 * with the custom user-facing banner message for all general consumer traffic.
 */
@Component
@RequiredArgsConstructor
public class MaintenanceModeFilter implements GlobalFilter, Ordered {

	private static final Logger log = LoggerFactory.getLogger(MaintenanceModeFilter.class);
	private static final String BEARER_PREFIX = "Bearer ";

	private final MaintenanceModeService maintenanceModeService;
	private final JwtUtil jwtUtil;
	private final ObjectMapper objectMapper = new ObjectMapper();

	@Override
	public Mono<Void> filter(ServerWebExchange exchange, GatewayFilterChain chain) {
		if (!maintenanceModeService.isMaintenanceActive()) {
			return chain.filter(exchange);
		}

		String path = exchange.getRequest().getURI().getPath();

		// 1. Bypass maintenance management and public status probe
		if (isMaintenanceStatusOrAdminEndpoint(path)) {
			return chain.filter(exchange);
		}

		// 2. Bypass Admin Authorization token if caller is an administrator
		String authHeader = exchange.getRequest().getHeaders().getFirst(HttpHeaders.AUTHORIZATION);
		if (authHeader != null && authHeader.startsWith(BEARER_PREFIX)) {
			try {
				String token = authHeader.substring(BEARER_PREFIX.length()).trim();
				Claims claims = jwtUtil.parseClaims(token);
				Object role = claims.get("role");
				if ("ADMIN".equalsIgnoreCase(String.valueOf(role))) {
					log.debug("Allowing admin user ({}) bypass during maintenance mode", claims.getSubject());
					return chain.filter(exchange);
				}
			} catch (Exception ignored) {
				// Fallthrough to reject if token is invalid or regular user
			}
		}

		// 3. Return HTTP 503 Service Unavailable with custom maintenance payload
		return respondServiceUnavailable(exchange);
	}

	private boolean isMaintenanceStatusOrAdminEndpoint(String path) {
		if (path == null) return false;
		return path.equals("/api/v1/gateway/maintenance/status")
				|| path.startsWith("/api/v1/gateway/maintenance")
				|| path.startsWith("/api/v1/admin/gateway/maintenance")
				|| path.startsWith("/api/admin/gateway/maintenance")
				|| path.startsWith("/api/auth/admin/")
				|| path.startsWith("/api/v1/admin/")
				|| path.startsWith("/api/admin/")
				|| path.startsWith("/admin/");
	}

	private Mono<Void> respondServiceUnavailable(ServerWebExchange exchange) {
		MaintenanceState state = maintenanceModeService.getState();
		ServerHttpResponse response = exchange.getResponse();
		response.setStatusCode(HttpStatus.SERVICE_UNAVAILABLE);
		response.getHeaders().setContentType(MediaType.APPLICATION_JSON);

		if (state.getEstimatedEndTime() != null) {
			long remainingSeconds = (state.getEstimatedEndTime() - System.currentTimeMillis()) / 1000;
			if (remainingSeconds > 0) {
				response.getHeaders().set(HttpHeaders.RETRY_AFTER, String.valueOf(remainingSeconds));
			}
		}

		Map<String, Object> body = new LinkedHashMap<>();
		body.put("code", HttpStatus.SERVICE_UNAVAILABLE.value());
		body.put("message", "System Under Maintenance");

		Map<String, Object> data = new LinkedHashMap<>();
		data.put("maintenance", true);
		data.put("title", state.getTitle());
		data.put("bannerMessage", state.getBannerMessage());
		data.put("startTime", state.getStartTime());
		data.put("estimatedEndTime", state.getEstimatedEndTime());
		data.put("updatedAt", state.getUpdatedAt());
		data.put("updatedBy", state.getUpdatedBy());
		body.put("data", data);

		byte[] bytes;
		try {
			bytes = objectMapper.writeValueAsString(body).getBytes(StandardCharsets.UTF_8);
		} catch (JsonProcessingException e) {
			bytes = "{\"code\":503,\"message\":\"System Under Maintenance\",\"data\":{\"maintenance\":true}}".getBytes(StandardCharsets.UTF_8);
		}

		DataBuffer buffer = response.bufferFactory().wrap(bytes);
		return response.writeWith(Mono.just(buffer));
	}

	@Override
	public int getOrder() {
		// Runs before AuthFilter (-1) so users receive clean 503 maintenance message
		return -2;
	}
}
