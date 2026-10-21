package com.peggy.base.discovery.sp2kp.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.ValidateEndpointRequest;
import com.peggy.base.discovery.sp2kp.dto.ValidationResultDTO;
import com.peggy.base.discovery.sp2kp.entity.ApiEndpointCatalog;
import com.peggy.base.discovery.sp2kp.entity.ApiEndpointObservation;
import com.peggy.base.discovery.sp2kp.enums.ObservationType;
import com.peggy.base.discovery.sp2kp.enums.VerificationStatus;
import com.peggy.base.discovery.sp2kp.mapper.ApiEndpointCatalogMapper;
import com.peggy.base.discovery.sp2kp.mapper.ApiEndpointObservationMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * Conservative validation engine for testing and classifying discovered endpoints.
 * Requires operator approval or active validation configuration before probing unverified endpoints.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class Sp2kpEndpointValidatorService {

	private final Sp2kpDiscoveryProperties properties;
	private final ApiEndpointCatalogMapper catalogMapper;
	private final ApiEndpointObservationMapper observationMapper;
	private final ObjectMapper objectMapper;

	public static final String KNOWN_PERBANDINGAN_HARGA_PATH = "/report/api/average-price/generate-perbandingan-harga";

	/**
	 * Validates an endpoint in the catalog under strict safety policies.
	 */
	@Transactional
	public ValidationResultDTO validateEndpoint(String endpointId, ValidateEndpointRequest request) {
		ApiEndpointCatalog endpoint = catalogMapper.selectById(endpointId);
		if (endpoint == null) {
			throw new BusinessException("Endpoint not found with id: " + endpointId);
		}

		// 1. Syntax and safety check
		validateEndpointScope(endpoint.getHost(), endpoint.getPath());

		// 2. Policy check: Require operator approval or active validation enabled
		boolean isKnownEndpoint = isKnownPerbandinganHargaEndpoint(endpoint.getPath());
		boolean operatorApproved = request != null && request.isOperatorApproved();

		if (!properties.isActiveValidationEnabled() && !operatorApproved) {
			log.warn("Validation request rejected: endpoint {} is unverified and neither activeValidationEnabled nor operatorApproved is true", endpoint.getPath());
			throw new BusinessException("Validation requires operator approval or active validation enabled in configuration.");
		}

		// 3. Rate-limit check
		applyRequestDelay();

		// 4. Execute controlled test probe
		ValidationResultDTO result = executeProbe(endpoint, request);

		// 5. Update catalog and record observation
		updateCatalogAfterValidation(endpoint, result);

		return result;
	}

	/**
	 * Executes an HTTP probe against the target endpoint.
	 */
	public ValidationResultDTO executeProbe(ApiEndpointCatalog endpoint, ValidateEndpointRequest request) {
		String host = endpoint.getHost();
		String path = endpoint.getPath();
		String method = endpoint.getHttpMethod();
		String fullUrl = "https://" + host + path;

		HttpClient client = HttpClient.newBuilder()
				.connectTimeout(Duration.ofMillis(properties.getConnectTimeoutMs()))
				.followRedirects(HttpClient.Redirect.NEVER)
				.build();

		try {
			HttpRequest httpRequest;
			if (isKnownPerbandinganHargaEndpoint(path)) {
				httpRequest = buildKnownEndpointRequest(fullUrl, request);
			} else if ("GET".equalsIgnoreCase(method)) {
				httpRequest = buildGetRequest(fullUrl, request);
			} else if ("POST".equalsIgnoreCase(method)) {
				// For unverified POST endpoints, do not send arbitrary payloads unless specifically supplied in testParams
				httpRequest = buildPostRequest(fullUrl, request);
			} else {
				// Default read-only probe
				httpRequest = buildGetRequest(fullUrl, request);
			}

			log.info("Executing controlled validation probe: {} {}", httpRequest.method(), fullUrl);
			HttpResponse<byte[]> response = client.send(httpRequest, HttpResponse.BodyHandlers.ofByteArray());
			int statusCode = response.statusCode();
			String contentType = response.headers().firstValue("Content-Type").orElse("application/octet-stream");
			byte[] bodyBytes = response.body();
			long sizeBytes = bodyBytes != null ? bodyBytes.length : 0;
			String bodyString = (bodyBytes != null && bodyBytes.length > 0)
					? new String(bodyBytes, StandardCharsets.UTF_8)
					: "";

			VerificationStatus status = classifyResponse(statusCode, contentType, bodyString);
			String evidenceSummary = buildEvidenceSummary(status, statusCode, contentType, sizeBytes);
			String sanitizedError = buildSanitizedError(status, statusCode, bodyString);

			return ValidationResultDTO.builder()
					.endpointId(endpoint.getId())
					.host(host)
					.path(path)
					.httpMethod(httpRequest.method())
					.status(status)
					.httpStatus(statusCode)
					.responseContentType(contentType)
					.responseSizeBytes(sizeBytes)
					.evidenceSummary(evidenceSummary)
					.sanitizedError(sanitizedError)
					.verifiedAt(LocalDateTime.now())
					.build();

		} catch (Exception e) {
			log.error("Validation probe failed for {}: {}", fullUrl, e.getMessage());
			return ValidationResultDTO.builder()
					.endpointId(endpoint.getId())
					.host(host)
					.path(path)
					.httpMethod(method)
					.status(VerificationStatus.UNKNOWN)
					.httpStatus(null)
					.evidenceSummary("Network or connection error")
					.sanitizedError(e.getMessage())
					.verifiedAt(LocalDateTime.now())
					.build();
		}
	}

	/**
	 * Builds a multipart/form-data request for the known endpoint:
	 * POST /report/api/average-price/generate-perbandingan-harga
	 */
	public HttpRequest buildKnownEndpointRequest(String fullUrl, ValidateEndpointRequest request) throws IOException {
		Map<String, String> formFields = new LinkedHashMap<>();

		// Use provided test params or compute dynamic recent dates (yesterday and day before)
		LocalDate today = LocalDate.now();
		String defaultTanggal = today.minusDays(1).format(DateTimeFormatter.ISO_LOCAL_DATE);
		String defaultTanggalPembanding = today.minusDays(2).format(DateTimeFormatter.ISO_LOCAL_DATE);

		if (request != null && request.getTestParams() != null && !request.getTestParams().isEmpty()) {
			formFields.putAll(request.getTestParams());
		}

		formFields.putIfAbsent("tanggal", defaultTanggal);
		formFields.putIfAbsent("tanggal_pembanding", defaultTanggalPembanding);

		String boundary = "----PeggyBoundary" + System.currentTimeMillis();
		byte[] multipartData = buildMultipartPayload(boundary, formFields);

		return HttpRequest.newBuilder()
				.uri(URI.create(fullUrl))
				.header("User-Agent", properties.getUserAgent())
				.header("Content-Type", "multipart/form-data; boundary=" + boundary)
				.header("Accept", "application/json, text/plain, */*")
				.timeout(Duration.ofMillis(properties.getReadTimeoutMs()))
				.POST(HttpRequest.BodyPublishers.ofByteArray(multipartData))
				.build();
	}

	public HttpRequest buildGetRequest(String fullUrl, ValidateEndpointRequest request) {
		URI uri = URI.create(fullUrl);
		if (request != null && request.getTestParams() != null && !request.getTestParams().isEmpty()) {
			StringBuilder query = new StringBuilder(uri.getQuery() == null ? "" : uri.getQuery());
			for (Map.Entry<String, String> entry : request.getTestParams().entrySet()) {
				if (!query.isEmpty()) query.append('&');
				query.append(entry.getKey()).append('=').append(entry.getValue());
			}
			String fullUriStr = fullUrl + (fullUrl.contains("?") ? "&" : "?") + query;
			uri = URI.create(fullUriStr);
		}

		return HttpRequest.newBuilder()
				.uri(uri)
				.header("User-Agent", properties.getUserAgent())
				.header("Accept", "application/json, text/plain, */*")
				.timeout(Duration.ofMillis(properties.getReadTimeoutMs()))
				.GET()
				.build();
	}

	public HttpRequest buildPostRequest(String fullUrl, ValidateEndpointRequest request) throws IOException {
		Map<String, String> formFields = (request != null && request.getTestParams() != null)
				? request.getTestParams()
				: Collections.emptyMap();

		String boundary = "----PeggyBoundary" + System.currentTimeMillis();
		byte[] multipartData = buildMultipartPayload(boundary, formFields);

		return HttpRequest.newBuilder()
				.uri(URI.create(fullUrl))
				.header("User-Agent", properties.getUserAgent())
				.header("Content-Type", "multipart/form-data; boundary=" + boundary)
				.header("Accept", "application/json, text/plain, */*")
				.timeout(Duration.ofMillis(properties.getReadTimeoutMs()))
				.POST(HttpRequest.BodyPublishers.ofByteArray(multipartData))
				.build();
	}

	public byte[] buildMultipartPayload(String boundary, Map<String, String> fields) throws IOException {
		ByteArrayOutputStream baos = new ByteArrayOutputStream();
		for (Map.Entry<String, String> entry : fields.entrySet()) {
			baos.write(("--" + boundary + "\r\n").getBytes(StandardCharsets.UTF_8));
			baos.write(("Content-Disposition: form-data; name=\"" + entry.getKey() + "\"\r\n\r\n").getBytes(StandardCharsets.UTF_8));
			baos.write((entry.getValue() + "\r\n").getBytes(StandardCharsets.UTF_8));
		}
		baos.write(("--" + boundary + "--\r\n").getBytes(StandardCharsets.UTF_8));
		return baos.toByteArray();
	}

	/**
	 * Robust classification of HTTP responses.
	 * HTTP 200 alone does NOT guarantee valid success.
	 */
	public VerificationStatus classifyResponse(int statusCode, String contentType, String body) {
		if (statusCode == 429) {
			return VerificationStatus.RATE_LIMITED;
		}
		if (statusCode == 401) {
			return VerificationStatus.AUTH_REQUIRED;
		}
		if (statusCode == 403) {
			return VerificationStatus.FORBIDDEN;
		}
		if (statusCode == 404) {
			return VerificationStatus.NOT_FOUND;
		}
		if (statusCode == 405) {
			return VerificationStatus.METHOD_MISMATCH;
		}
		if (statusCode == 400 || statusCode == 422) {
			return VerificationStatus.VALIDATION_ERROR;
		}
		if (statusCode >= 500) {
			return VerificationStatus.SERVER_ERROR;
		}

		if (statusCode == 200 || statusCode == 201) {
			if (body == null || body.isBlank() || "[]".equals(body.trim()) || "{}".equals(body.trim())) {
				return VerificationStatus.VERIFIED_EMPTY;
			}

			// Check if response is an HTML error page masquerading as 200
			if (contentType != null && contentType.contains("text/html")) {
				String lower = body.toLowerCase();
				if (lower.contains("404 not found") || lower.contains("halaman tidak ditemukan") || lower.contains("error")) {
					return VerificationStatus.NOT_FOUND;
				}
			}

			// Check for JSON error envelope e.g. { "status": "error", "message": "..." }
			if (contentType != null && contentType.contains("json")) {
				try {
					JsonNode json = objectMapper.readTree(body);
					if (json.has("status") && "error".equalsIgnoreCase(json.path("status").asText())) {
						return VerificationStatus.VALIDATION_ERROR;
					}
					if (json.has("success") && !json.path("success").asBoolean(true)) {
						return VerificationStatus.VALIDATION_ERROR;
					}
				} catch (Exception ignored) {
				}
			}

			return VerificationStatus.VERIFIED_SUCCESS;
		}

		return VerificationStatus.UNKNOWN;
	}

	private String buildEvidenceSummary(VerificationStatus status, int statusCode, String contentType, long sizeBytes) {
		return String.format("HTTP %d, Content-Type: %s, Size: %d bytes -> Result: %s",
				statusCode, contentType != null ? contentType : "none", sizeBytes, status.name());
	}

	private String buildSanitizedError(VerificationStatus status, int statusCode, String body) {
		if (status == VerificationStatus.VERIFIED_SUCCESS || status == VerificationStatus.VERIFIED_EMPTY) {
			return null;
		}
		if (body == null || body.isBlank()) {
			return "HTTP status " + statusCode;
		}
		// Strip sensitive tokens or passwords
		String sanitized = body.replaceAll("(?i)(password|token|secret)[\"']?\\s*:\\s*[\"'][^\"']+[\"']", "$1:\"[REDACTED]\"");
		return sanitized.length() > 300 ? sanitized.substring(0, 300) + "..." : sanitized;
	}

	private void updateCatalogAfterValidation(ApiEndpointCatalog endpoint, ValidationResultDTO result) {
		endpoint.setVerificationStatus(result.getStatus().name());
		endpoint.setLastVerifiedAt(result.getVerifiedAt());
		endpoint.setLastObservedAt(result.getVerifiedAt());
		endpoint.setLastHttpStatus(result.getHttpStatus());
		endpoint.setResponseContentType(result.getResponseContentType());
		if (result.getStatus() == VerificationStatus.VERIFIED_SUCCESS) {
			endpoint.setConfidence("HIGH");
		}
		catalogMapper.updateById(endpoint);

		// Record observation
		ApiEndpointObservation obs = ApiEndpointObservation.builder()
				.endpointId(endpoint.getId())
				.observationType(ObservationType.ACTIVE_PROBE.name())
				.observedAt(result.getVerifiedAt())
				.httpStatus(result.getHttpStatus())
				.responseContentType(result.getResponseContentType())
				.responseSizeBytes(result.getResponseSizeBytes())
				.evidenceSummary(result.getEvidenceSummary())
				.sanitizedError(result.getSanitizedError())
				.build();
		observationMapper.insert(obs);
	}

	private void validateEndpointScope(String host, String path) {
		if (host == null || !host.equalsIgnoreCase(properties.getApiHost())) {
			throw new BusinessException("Endpoint host '" + host + "' does not match configured target host: " + properties.getApiHost());
		}
		if (path == null || !path.startsWith(properties.getApiPrefix())) {
			throw new BusinessException("Endpoint path '" + path + "' does not match configured API prefix: " + properties.getApiPrefix());
		}
		if (path.contains("..") || path.contains("\\")) {
			throw new BusinessException("Invalid endpoint path syntax: path traversal characters detected.");
		}
	}

	public boolean isKnownPerbandinganHargaEndpoint(String path) {
		if (path == null) return false;
		return path.contains("average-price/generate-perbandingan-harga");
	}

	private void applyRequestDelay() {
		if (properties.getRequestDelayMs() > 0) {
			try {
				Thread.sleep(properties.getRequestDelayMs());
			} catch (InterruptedException ignored) {
				Thread.currentThread().interrupt();
			}
		}
	}
}
