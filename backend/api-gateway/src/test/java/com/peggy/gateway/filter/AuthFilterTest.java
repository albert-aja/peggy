package com.peggy.gateway.filter;

import com.peggy.gateway.infrastructure.cache.RedisService;
import com.peggy.gateway.security.JwtUtil;
import io.jsonwebtoken.Claims;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.cloud.gateway.filter.GatewayFilterChain;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.mock.http.server.reactive.MockServerHttpRequest;
import org.springframework.mock.web.server.MockServerWebExchange;
import reactor.core.publisher.Mono;
import reactor.test.StepVerifier;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthFilterTest {

	@Mock
	private JwtUtil jwtUtil;

	@Mock
	private RedisService redisService;

	@Mock
	private GatewayFilterChain chain;

	private AuthFilter filter;

	@BeforeEach
	void setUp() {
		filter = new AuthFilter(jwtUtil, redisService);
		lenient().when(chain.filter(any())).thenReturn(Mono.empty());
	}

	@Test
	@DisplayName("Public path like /api/auth/login skips token check and forwards")
	void testPublicPathBypassesAuth() {
		MockServerHttpRequest request = MockServerHttpRequest.post("/api/auth/login").build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
		verify(chain).filter(any());
	}

	@Test
	@DisplayName("Token in Redis blacklist is rejected with HTTP 401 Unauthorized")
	void testBlacklistedTokenRejected() {
		String token = "blacklisted-jwt-token";
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets")
				.header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
				.build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		when(redisService.isTokenBlacklisted(token)).thenReturn(true);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
		verify(chain, never()).filter(any());
	}

	@Test
	@DisplayName("Valid non-blacklisted token injects X-User-Id header downstream")
	void testValidTokenInjectsHeaders() {
		String token = "valid-jwt-token";
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets")
				.header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
				.build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		when(redisService.isTokenBlacklisted(token)).thenReturn(false);

		Claims mockClaims = mock(Claims.class);
		when(mockClaims.getSubject()).thenReturn("99");
		when(mockClaims.get("role")).thenReturn("ROLE_USER");
		when(jwtUtil.parseClaims(token)).thenReturn(mockClaims);
		when(redisService.isUserRevoked(99L)).thenReturn(false);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
		verify(chain).filter(argThat(ex ->
				"99".equals(ex.getRequest().getHeaders().getFirst("X-User-Id")) &&
						"ROLE_USER".equals(ex.getRequest().getHeaders().getFirst("X-User-Role"))
		));
	}

	@Test
	@DisplayName("Token issued before its device was revoked is rejected; newer token passes")
	void testRevokedDeviceRejected() {
		String token = "device-token";
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets")
				.header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
				.header("X-Device-Id", "dev-1")
				.build();

		Claims claims = mock(Claims.class);
		when(claims.getSubject()).thenReturn("99");
		when(jwtUtil.parseClaims(token)).thenReturn(claims);
		when(redisService.getDeviceRevokedAt(99L, "dev-1")).thenReturn(5000L);

		when(claims.getIssuedAt()).thenReturn(new java.util.Date(4000L));
		MockServerWebExchange stale = MockServerWebExchange.from(request);
		StepVerifier.create(filter.filter(stale, chain)).verifyComplete();
		assertThat(stale.getResponse().getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

		when(claims.getIssuedAt()).thenReturn(new java.util.Date(6000L));
		MockServerWebExchange fresh = MockServerWebExchange.from(request);
		StepVerifier.create(filter.filter(fresh, chain)).verifyComplete();
		assertThat(fresh.getResponse().getStatusCode()).isNull();
	}
}
