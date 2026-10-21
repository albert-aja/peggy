package com.peggy.gateway.filter;

import com.peggy.gateway.infrastructure.cache.RateLimitResult;
import com.peggy.gateway.infrastructure.cache.RedisKeyConstants;
import com.peggy.gateway.infrastructure.cache.RedisService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.http.HttpStatus;
import org.springframework.mock.http.server.reactive.MockServerHttpRequest;
import org.springframework.mock.web.server.MockServerWebExchange;
import reactor.core.publisher.Mono;
import reactor.test.StepVerifier;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class RateLimitFilterTest {

	@Mock
	private RedisService redisService;

	@Mock
	private GatewayFilterChain chain;

	private RateLimitFilter filter;

	@BeforeEach
	void setUp() {
		filter = new RateLimitFilter(redisService);
		org.mockito.Mockito.lenient().when(chain.filter(org.mockito.ArgumentMatchers.any())).thenReturn(Mono.empty());
	}

	@Test
	@DisplayName("Authenticated request under limit is allowed and forwards chain")
	void testAuthenticatedRequestAllowed() {
		String userId = "101";
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/transactions")
				.header("X-User-Id", userId)
				.build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		String expectedKey = String.format(RedisKeyConstants.RATE_LIMIT_USER, userId);
		when(redisService.checkRateLimit(eq(expectedKey), eq(120L), anyLong()))
				.thenReturn(RateLimitResult.allowed(10, 120, 50));

		StepVerifier.create(filter.filter(exchange, chain))
				.verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull(); // Not intercepted/blocked
	}

	@Test
	@DisplayName("Request exceeding limit is blocked with HTTP 429 Too Many Requests")
	void testRateLimitExceededReturns429() {
		String userId = "202";
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets")
				.header("X-User-Id", userId)
				.build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		String expectedKey = String.format(RedisKeyConstants.RATE_LIMIT_USER, userId);
		when(redisService.checkRateLimit(eq(expectedKey), eq(120L), anyLong()))
				.thenReturn(RateLimitResult.blocked(121, 120, 45));

		StepVerifier.create(filter.filter(exchange, chain))
				.verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isEqualTo(HttpStatus.TOO_MANY_REQUESTS);
		assertThat(exchange.getResponse().getHeaders().getFirst("X-RateLimit-Limit")).isEqualTo("120");
		assertThat(exchange.getResponse().getHeaders().getFirst("X-RateLimit-Remaining")).isEqualTo("0");
		assertThat(exchange.getResponse().getHeaders().getFirst("X-RateLimit-Reset")).isEqualTo("45");
		assertThat(exchange.getResponse().getHeaders().getFirst("Retry-After")).isEqualTo("45");
	}

	@Test
	@DisplayName("Anonymous request is keyed by IP and capped at 30 requests/minute")
	void testAnonymousRequestKeyedByIp() {
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/auth/login")
				.remoteAddress(new java.net.InetSocketAddress("192.168.1.100", 8080))
				.build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		String expectedKey = String.format(RedisKeyConstants.RATE_LIMIT_IP, "192.168.1.100");
		when(redisService.checkRateLimit(eq(expectedKey), eq(30L), anyLong()))
				.thenReturn(RateLimitResult.allowed(1, 30, 60));

		StepVerifier.create(filter.filter(exchange, chain))
				.verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
	}
}
