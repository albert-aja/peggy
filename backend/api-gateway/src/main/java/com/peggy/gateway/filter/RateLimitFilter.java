package com.peggy.gateway.filter;

import com.peggy.gateway.infrastructure.cache.RateLimitResult;
import com.peggy.gateway.infrastructure.cache.RedisKeyConstants;
import com.peggy.gateway.infrastructure.cache.RedisService;
import lombok.RequiredArgsConstructor;
import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.cloud.gateway.filter.GlobalFilter;
import org.springframework.core.Ordered;
import org.springframework.core.io.buffer.DataBuffer;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.server.reactive.ServerHttpRequest;
import org.springframework.http.server.reactive.ServerHttpResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ServerWebExchange;
import reactor.core.publisher.Mono;

import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

/**
 * Distributed reactive rate limiting filter using Redis atomic counters:
 * - Authenticated requests: 120 requests/minute per user.
 * - Anonymous/Public requests: 30 requests/minute per client IP.
 * Appends standard X-RateLimit-* headers to responses and returns HTTP 429
 * if limits are breached.
 */
@Component
@RequiredArgsConstructor
public class RateLimitFilter implements GlobalFilter, Ordered {

	private static final String USER_ID_HEADER = "X-User-Id";
	private static final long AUTHENTICATED_LIMIT = 120L;
	private static final long ANONYMOUS_LIMIT = 30L;
	private static final long WINDOW_SECONDS = 60L;

	private static final String RATE_LIMIT_EXCEEDED_BODY =
			"{\"code\":429,\"message\":\"Too many requests. Please slow down.\",\"data\":null}";

	private final RedisService redisService;

	@Override
	public Mono<Void> filter(ServerWebExchange exchange, GatewayFilterChain chain) {
		ServerHttpRequest request = exchange.getRequest();
		String userId = request.getHeaders().getFirst(USER_ID_HEADER);

		String rateLimitKey;
		long limit;

		if (userId != null && !userId.isBlank()) {
			rateLimitKey = String.format(RedisKeyConstants.RATE_LIMIT_USER, userId);
			limit = AUTHENTICATED_LIMIT;
		} else {
			String clientIp = resolveClientIp(request);
			rateLimitKey = String.format(RedisKeyConstants.RATE_LIMIT_IP, clientIp);
			limit = ANONYMOUS_LIMIT;
		}

		RateLimitResult result = redisService.checkRateLimit(rateLimitKey, limit, WINDOW_SECONDS);

		if (result.limited()) {
			ServerHttpResponse response = exchange.getResponse();
			response.setStatusCode(HttpStatus.TOO_MANY_REQUESTS);
			response.getHeaders().setContentType(MediaType.APPLICATION_JSON);
			response.getHeaders().set("X-RateLimit-Limit", String.valueOf(result.limit()));
			response.getHeaders().set("X-RateLimit-Remaining", "0");
			response.getHeaders().set("X-RateLimit-Reset", String.valueOf(result.resetSeconds()));
			response.getHeaders().set(HttpHeaders.RETRY_AFTER, String.valueOf(result.resetSeconds()));

			byte[] bytes = RATE_LIMIT_EXCEEDED_BODY.getBytes(StandardCharsets.UTF_8);
			DataBuffer buffer = response.bufferFactory().wrap(bytes);
			return response.writeWith(Mono.just(buffer));
		}

		// Inject rate limit headers on downstream response
		exchange.getResponse().beforeCommit(() -> {
			HttpHeaders headers = exchange.getResponse().getHeaders();
			headers.set("X-RateLimit-Limit", String.valueOf(result.limit()));
			headers.set("X-RateLimit-Remaining", String.valueOf(result.remaining()));
			headers.set("X-RateLimit-Reset", String.valueOf(result.resetSeconds()));
			return Mono.empty();
		});

		return chain.filter(exchange);
	}

	private String resolveClientIp(ServerHttpRequest request) {
		String forwarded = request.getHeaders().getFirst("X-Forwarded-For");
		if (forwarded != null && !forwarded.isBlank()) {
			return forwarded.split(",")[0].trim();
		}
		InetSocketAddress remoteAddress = request.getRemoteAddress();
		if (remoteAddress != null && remoteAddress.getAddress() != null) {
			return remoteAddress.getAddress().getHostAddress();
		}
		return "unknown-ip";
	}

	@Override
	public int getOrder() {
		// Runs directly after AuthFilter (-1)
		return 0;
	}
}
