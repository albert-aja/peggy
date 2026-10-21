package com.peggy.base.discovery.sp2kp;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.ValidateEndpointRequest;
import com.peggy.base.discovery.sp2kp.dto.ValidationResultDTO;
import com.peggy.base.discovery.sp2kp.entity.ApiEndpointCatalog;
import com.peggy.base.discovery.sp2kp.enums.VerificationStatus;
import com.peggy.base.discovery.sp2kp.mapper.ApiEndpointCatalogMapper;
import com.peggy.base.discovery.sp2kp.mapper.ApiEndpointObservationMapper;
import com.peggy.base.discovery.sp2kp.service.Sp2kpEndpointValidatorService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.io.IOException;
import java.net.http.HttpRequest;
import java.nio.charset.StandardCharsets;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class Sp2kpEndpointValidatorServiceTest {

	private Sp2kpDiscoveryProperties properties;
	private ObjectMapper objectMapper;

	@Mock
	private ApiEndpointCatalogMapper catalogMapper;

	@Mock
	private ApiEndpointObservationMapper observationMapper;

	private Sp2kpEndpointValidatorService service;

	@BeforeEach
	void setUp() {
		properties = new Sp2kpDiscoveryProperties();
		properties.setActiveValidationEnabled(false); // default disabled
		objectMapper = new ObjectMapper();
		service = new Sp2kpEndpointValidatorService(properties, catalogMapper, observationMapper, objectMapper);
	}

	@Test
	@DisplayName("Should reject validation when operator approval is absent and active validation is disabled")
	void testRejectionWithoutApproval() {
		ApiEndpointCatalog ep = ApiEndpointCatalog.builder()
				.id("ep-1")
				.host("api-sp2kp.kemendag.go.id")
				.path("/report/api/average-price/test")
				.httpMethod("GET")
				.build();

		when(catalogMapper.selectById("ep-1")).thenReturn(ep);

		ValidateEndpointRequest unapprovedRequest = ValidateEndpointRequest.builder()
				.operatorApproved(false)
				.build();

		assertThatThrownBy(() -> service.validateEndpoint("ep-1", unapprovedRequest))
				.isInstanceOf(BusinessException.class)
				.hasMessageContaining("operator approval");
	}

	@Test
	@DisplayName("Should build valid multipart form-data payload for the known endpoint")
	void testBuildKnownEndpointRequest() throws IOException {
		String url = "https://api-sp2kp.kemendag.go.id/report/api/average-price/generate-perbandingan-harga";
		ValidateEndpointRequest request = ValidateEndpointRequest.builder()
				.operatorApproved(true)
				.testParams(Map.of("tanggal", "2026-06-05", "tanggal_pembanding", "2026-06-04"))
				.build();

		HttpRequest httpRequest = service.buildKnownEndpointRequest(url, request);

		assertThat(httpRequest.method()).isEqualTo("POST");
		assertThat(httpRequest.uri().toString()).isEqualTo(url);
		assertThat(httpRequest.headers().firstValue("Content-Type").orElse(""))
				.startsWith("multipart/form-data; boundary=");
	}

	@Test
	@DisplayName("Should classify HTTP responses accurately and not rely solely on HTTP 200")
	void testClassifyResponse() {
		// Valid JSON success
		assertThat(service.classifyResponse(200, "application/json", "{\"status\": \"ok\", \"data\": [1,2]}"))
				.isEqualTo(VerificationStatus.VERIFIED_SUCCESS);

		// Empty response
		assertThat(service.classifyResponse(200, "application/json", "[]"))
				.isEqualTo(VerificationStatus.VERIFIED_EMPTY);
		assertThat(service.classifyResponse(200, "application/json", ""))
				.isEqualTo(VerificationStatus.VERIFIED_EMPTY);

		// HTTP 200 with HTML 404 error page (SPA fallback)
		assertThat(service.classifyResponse(200, "text/html", "<html><body>404 Not Found</body></html>"))
				.isEqualTo(VerificationStatus.NOT_FOUND);

		// Rate limited
		assertThat(service.classifyResponse(429, "text/plain", "Too Many Requests"))
				.isEqualTo(VerificationStatus.RATE_LIMITED);

		// Method mismatch
		assertThat(service.classifyResponse(405, "application/json", "Method Not Allowed"))
				.isEqualTo(VerificationStatus.METHOD_MISMATCH);

		// Auth required
		assertThat(service.classifyResponse(401, "application/json", "Unauthorized"))
				.isEqualTo(VerificationStatus.AUTH_REQUIRED);

		// Forbidden
		assertThat(service.classifyResponse(403, "text/plain", "Forbidden"))
				.isEqualTo(VerificationStatus.FORBIDDEN);

		// Validation error
		assertThat(service.classifyResponse(400, "application/json", "Bad Request"))
				.isEqualTo(VerificationStatus.VALIDATION_ERROR);

		// Server error
		assertThat(service.classifyResponse(500, "application/json", "Internal Server Error"))
				.isEqualTo(VerificationStatus.SERVER_ERROR);
	}
}
