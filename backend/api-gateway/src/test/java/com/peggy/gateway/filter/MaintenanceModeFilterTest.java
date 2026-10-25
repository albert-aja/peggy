package com.peggy.gateway.filter;

import com.peggy.gateway.infrastructure.cache.RedisService;
import com.peggy.gateway.maintenance.MaintenanceModeService;
import com.peggy.gateway.maintenance.MaintenanceState;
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
class MaintenanceModeFilterTest {

	@Mock
	private RedisService redisService;

	@Mock
	private JwtUtil jwtUtil;

	@Mock
	private GatewayFilterChain chain;

	private MaintenanceModeService maintenanceModeService;
	private MaintenanceModeFilter filter;

	@BeforeEach
	void setUp() {
		maintenanceModeService = new MaintenanceModeService(redisService);
		filter = new MaintenanceModeFilter(maintenanceModeService, jwtUtil);
		lenient().when(chain.filter(any())).thenReturn(Mono.empty());
	}

	@Test
	@DisplayName("When maintenance mode is OFF, requests pass through smoothly")
	void testMaintenanceInactiveAllowsTraffic() {
		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets").build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
		verify(chain).filter(any());
	}

	@Test
	@DisplayName("When maintenance mode is ON, consumer mobile requests receive HTTP 503 Service Unavailable")
	void testMaintenanceActiveReturns503ForConsumerRequests() {
		maintenanceModeService.toggle("superadmin", "Emergency Database Optimization", "Service Interruption", null);

		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets").build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isEqualTo(HttpStatus.SERVICE_UNAVAILABLE);
		verify(chain, never()).filter(any());
	}

	@Test
	@DisplayName("Public maintenance status endpoint is always accessible even during active maintenance")
	void testPublicStatusEndpointBypassesMaintenance() {
		maintenanceModeService.toggle("superadmin", "Scheduled Upgrades", "Maintenance", null);

		MockServerHttpRequest request = MockServerHttpRequest.get("/api/v1/gateway/maintenance/status").build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
		verify(chain).filter(any());
	}

	@Test
	@DisplayName("Admin paths bypass maintenance mode unconditionally")
	void testAdminPathsBypassMaintenance() {
		maintenanceModeService.toggle("superadmin", "Scheduled Upgrades", "Maintenance", null);

		MockServerHttpRequest request = MockServerHttpRequest.get("/api/v1/admin/gateway/maintenance").build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
		verify(chain).filter(any());
	}

	@Test
	@DisplayName("Admin user with ADMIN role token can access any endpoint during maintenance")
	void testAdminUserTokenBypassesMaintenance() {
		maintenanceModeService.toggle("superadmin", "Scheduled Upgrades", "Maintenance", null);

		Claims claims = mock(Claims.class);
		when(claims.get("role")).thenReturn("ADMIN");
		when(claims.getSubject()).thenReturn("999");
		when(jwtUtil.parseClaims("admin-jwt")).thenReturn(claims);

		MockServerHttpRequest request = MockServerHttpRequest.get("/api/pockets")
				.header(HttpHeaders.AUTHORIZATION, "Bearer admin-jwt")
				.build();
		MockServerWebExchange exchange = MockServerWebExchange.from(request);

		StepVerifier.create(filter.filter(exchange, chain)).verifyComplete();

		assertThat(exchange.getResponse().getStatusCode()).isNull();
		verify(chain).filter(any());
	}

	@Test
	@DisplayName("1-Tap Toggle correctly switches maintenance on and off")
	void testOneTapToggleCycle() {
		assertThat(maintenanceModeService.isMaintenanceActive()).isFalse();

		MaintenanceState state1 = maintenanceModeService.toggle("admin1", "Custom Banner", "Custom Title", null);
		assertThat(state1.isEnabled()).isTrue();
		assertThat(state1.getBannerMessage()).isEqualTo("Custom Banner");
		assertThat(maintenanceModeService.isMaintenanceActive()).isTrue();

		MaintenanceState state2 = maintenanceModeService.toggle("admin1", null, null, null);
		assertThat(state2.isEnabled()).isFalse();
		assertThat(maintenanceModeService.isMaintenanceActive()).isFalse();
	}
}
