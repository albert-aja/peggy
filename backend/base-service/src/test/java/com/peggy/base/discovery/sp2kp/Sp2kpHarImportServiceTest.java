package com.peggy.base.discovery.sp2kp;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.dto.HarImportResultDTO;
import com.peggy.base.discovery.sp2kp.service.Sp2kpHarImportService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.io.ByteArrayInputStream;
import java.nio.charset.StandardCharsets;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class Sp2kpHarImportServiceTest {

	private Sp2kpDiscoveryProperties properties;
	private ObjectMapper objectMapper;
	private Sp2kpHarImportService service;

	@BeforeEach
	void setUp() {
		properties = new Sp2kpDiscoveryProperties();
		objectMapper = new ObjectMapper();
		service = new Sp2kpHarImportService(properties, objectMapper);
	}

	@Test
	@DisplayName("Should extract matching SP2KP requests, parameters, and form fields from HAR")
	void testParseHarStream() {
		String harJson = """
				{
					"log": {
						"version": "1.2",
						"creator": { "name": "Chrome DevTools", "version": "128" },
						"entries": [
							{
								"request": {
									"method": "POST",
									"url": "https://api-sp2kp.kemendag.go.id/report/api/average-price/generate-perbandingan-harga",
									"headers": [
										{ "name": "Content-Type", "value": "multipart/form-data; boundary=----WebKitFormBoundary123" },
										{ "name": "Authorization", "value": "Bearer secret_admin_token" },
										{ "name": "Cookie", "value": "session=abc; TS01=xyz" }
									],
									"queryString": [
										{ "name": "format", "value": "json" }
									],
									"postData": {
										"mimeType": "multipart/form-data",
										"params": [
											{ "name": "tanggal", "value": "2026-06-05" },
											{ "name": "tanggal_pembanding", "value": "2026-06-04" }
										]
									}
								},
								"response": {
									"status": 200,
									"headers": [
										{ "name": "Content-Type", "value": "application/json" }
									],
									"content": {
										"size": 1024,
										"mimeType": "application/json",
										"text": "{\\"status\\":\\"success\\",\\"data\\":[{\\"commodity_id\\":1,\\"commodity_name\\":\\"Beras\\",\\"price\\":14500}]}"
									}
								}
							},
							{
								"request": {
									"method": "GET",
									"url": "https://api-sp2kp.kemendag.go.id/unrelated/api/ping",
									"headers": []
								},
								"response": { "status": 200 }
							},
							{
								"request": {
									"method": "GET",
									"url": "https://www.google.com/analytics.js",
									"headers": []
								},
								"response": { "status": 200 }
							}
						]
					}
				}
				""";

		HarImportResultDTO summary = new HarImportResultDTO();
		ByteArrayInputStream is = new ByteArrayInputStream(harJson.getBytes(StandardCharsets.UTF_8));

		List<DiscoveredCandidate> candidates = service.parseHarStream(is, "sp2kp-session.har", summary);

		assertThat(summary.getTotalEntriesInFile()).isEqualTo(3);
		assertThat(summary.getMatchingRequestsFound()).isEqualTo(1);
		assertThat(candidates).hasSize(1);

		DiscoveredCandidate c = candidates.get(0);
		assertThat(c.getHost()).isEqualTo("api-sp2kp.kemendag.go.id");
		assertThat(c.getPath()).isEqualTo("/report/api/average-price/generate-perbandingan-harga");
		assertThat(c.getHttpMethod()).isEqualTo("POST");
		assertThat(c.getQueryParameters()).contains("format");
		assertThat(c.getRequestFields()).containsExactlyInAnyOrder("tanggal", "tanggal_pembanding");
		assertThat(c.getHttpStatus()).isEqualTo(200);
		assertThat(c.getResponseContentType()).isEqualTo("application/json");

		// Sensitive headers check
		assertThat(Sp2kpHarImportService.isSensitiveHeader("Authorization")).isTrue();
		assertThat(Sp2kpHarImportService.isSensitiveHeader("Cookie")).isTrue();
		assertThat(Sp2kpHarImportService.isSensitiveHeader("Set-Cookie")).isTrue();
		assertThat(Sp2kpHarImportService.isSensitiveHeader("Accept")).isFalse();

		// Structural schema summary check
		assertThat(c.getResponseBodySummary()).contains("\"status\": string");
		assertThat(c.getResponseBodySummary()).contains("\"data\": [");
	}
}
