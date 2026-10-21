package com.peggy.base.discovery.sp2kp;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.ValidateEndpointRequest;
import com.peggy.base.discovery.sp2kp.dto.ValidationResultDTO;
import com.peggy.base.discovery.sp2kp.entity.ApiEndpointCatalog;
import com.peggy.base.discovery.sp2kp.mapper.ApiDiscoveryAssetMapper;
import com.peggy.base.discovery.sp2kp.mapper.ApiEndpointCatalogMapper;
import com.peggy.base.discovery.sp2kp.mapper.ApiEndpointObservationMapper;
import com.peggy.base.discovery.sp2kp.service.Sp2kpAssetCrawlerService;
import com.peggy.base.discovery.sp2kp.service.Sp2kpEndpointValidatorService;
import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Map;
import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Manual integration-test profile for operator-approved tests against the live SP2KP service.
 * Disabled by default during standard automated maven builds.
 * Enable explicitly when validating live connectivity.
 */
@Tag("manual-live-test")
@ExtendWith(MockitoExtension.class)
class Sp2kpLiveIntegrationTest {

	@Mock
	private ApiDiscoveryAssetMapper assetMapper;

	@Mock
	private ApiEndpointCatalogMapper catalogMapper;

	@Mock
	private ApiEndpointObservationMapper observationMapper;

	@Test
	@Disabled("Manual live integration test - run explicitly with operator approval")
	@DisplayName("Live test: fetch SP2KP frontend HTML and extract script tags")
	void testLiveFrontendCrawl() throws Exception {
		Sp2kpDiscoveryProperties properties = new Sp2kpDiscoveryProperties();
		Sp2kpAssetCrawlerService service = new Sp2kpAssetCrawlerService(properties, assetMapper);

		HttpClient client = HttpClient.newBuilder()
				.connectTimeout(Duration.ofSeconds(10))
				.build();

		HttpRequest request = HttpRequest.newBuilder()
				.uri(URI.create(properties.getBaseUrl()))
				.header("User-Agent", properties.getUserAgent())
				.GET()
				.build();

		HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
		assertThat(response.statusCode()).isEqualTo(200);

		Set<String> scriptUrls = service.extractScriptUrls(properties.getBaseUrl(), response.body());
		assertThat(scriptUrls).isNotEmpty();
		System.out.println("Discovered live script assets: " + scriptUrls.size());
	}

	@Test
	@Disabled("Manual live integration test - run explicitly with operator approval")
	@DisplayName("Live test: execute controlled validation probe against known endpoint")
	void testLiveValidationProbeAgainstKnownEndpoint() {
		Sp2kpDiscoveryProperties properties = new Sp2kpDiscoveryProperties();
		properties.setActiveValidationEnabled(true);
		ObjectMapper objectMapper = new ObjectMapper();

		Sp2kpEndpointValidatorService validator = new Sp2kpEndpointValidatorService(
				properties, catalogMapper, observationMapper, objectMapper
		);

		LocalDate today = LocalDate.now();
		String yesterday = today.minusDays(1).format(DateTimeFormatter.ISO_LOCAL_DATE);
		String dayBefore = today.minusDays(2).format(DateTimeFormatter.ISO_LOCAL_DATE);

		ApiEndpointCatalog endpoint = ApiEndpointCatalog.builder()
				.id("live-test-endpoint")
				.host("api-sp2kp.kemendag.go.id")
				.path("/report/api/average-price/generate-perbandingan-harga")
				.httpMethod("POST")
				.requestContentType("multipart/form-data")
				.build();

		ValidateEndpointRequest request = ValidateEndpointRequest.builder()
				.operatorApproved(true)
				.testParams(Map.of("tanggal", yesterday, "tanggal_pembanding", dayBefore))
				.reason("Manual operator-approved live integration test")
				.build();

		ValidationResultDTO result = validator.executeProbe(endpoint, request);
		System.out.println("Live validation outcome: " + result.getStatus() + ", HTTP " + result.getHttpStatus());
		assertThat(result.getStatus()).isNotNull();
	}
}
