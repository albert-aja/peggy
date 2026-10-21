package com.peggy.base.discovery.sp2kp.controller;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.discovery.sp2kp.dto.*;
import com.peggy.base.discovery.sp2kp.service.Sp2kpCatalogService;
import com.peggy.base.discovery.sp2kp.service.Sp2kpEndpointValidatorService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.InputStream;

/**
 * Administrative REST endpoints for SP2KP API endpoint discovery, catalog management,
 * HAR imports, and controlled validation testing.
 */
@Slf4j
@RestController
@RequestMapping({"/admin/api-discovery", "/api/admin/api-discovery", "/api/v1/admin/api-discovery"})
@RequiredArgsConstructor
public class AdminApiDiscoveryController {

	private final Sp2kpCatalogService catalogService;
	private final Sp2kpEndpointValidatorService validatorService;
	private final AuditLogService auditLogService;

	/**
	 * Starts an automated discovery run (passive asset crawl & JS static analysis).
	 * Does not trigger active endpoint probing.
	 */
	@PostMapping("/runs")
	public BaseResponse<DiscoveryRunDTO> startDiscoveryRun(
			@RequestBody(required = false) StartRunRequest request,
			HttpServletRequest httpRequest) {

		log.info("Admin initiated SP2KP discovery run");
		DiscoveryRunDTO run = catalogService.executeDiscoveryRun(request != null ? request : new StartRunRequest());

		auditLogService.record(0L, "ADMIN", "START_DISCOVERY_RUN", "API_DISCOVERY_RUN",
				null, "Initiated SP2KP discovery run: " + run.getId(), getClientIp(httpRequest));

		return BaseResponse.ok(run);
	}

	/**
	 * Lists discovery runs with pagination and optional status filter.
	 */
	@GetMapping("/runs")
	public BaseResponse<Page<DiscoveryRunDTO>> listRuns(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "20") long size,
			@RequestParam(required = false) String status) {

		Page<DiscoveryRunDTO> runs = catalogService.listRuns(page, size, status);
		return BaseResponse.ok(runs);
	}

	/**
	 * Retrieves discovery run details including run summary and observations.
	 */
	@GetMapping("/runs/{id}")
	public BaseResponse<DiscoveryRunDTO> getRunDetails(@PathVariable String id) {
		DiscoveryRunDTO run = catalogService.getRunDetails(id);
		if (run == null) {
			return BaseResponse.error("Discovery run not found with id: " + id);
		}
		return BaseResponse.ok(run);
	}

	/**
	 * Lists discovered endpoints with filtering and pagination.
	 */
	@GetMapping("/endpoints")
	public BaseResponse<Page<EndpointCatalogDTO>> listEndpoints(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "20") long size,
			@RequestParam(required = false) String host,
			@RequestParam(required = false) String path,
			@RequestParam(required = false) String httpMethod,
			@RequestParam(required = false) String verificationStatus,
			@RequestParam(required = false) String discoverySource,
			@RequestParam(required = false) String confidence) {

		Page<EndpointCatalogDTO> endpoints = catalogService.listEndpoints(
				page, size, host, path, httpMethod, verificationStatus, discoverySource, confidence
		);
		return BaseResponse.ok(endpoints);
	}

	/**
	 * Retrieves single endpoint details and historical observations.
	 */
	@GetMapping("/endpoints/{id}")
	public BaseResponse<EndpointCatalogDTO> getEndpointDetails(@PathVariable String id) {
		EndpointCatalogDTO endpoint = catalogService.getEndpointDetails(id);
		if (endpoint == null) {
			return BaseResponse.error("Endpoint not found with id: " + id);
		}
		return BaseResponse.ok(endpoint);
	}

	/**
	 * Imports a browser DevTools HTTP Archive (HAR) file.
	 * Redacts cookies, tokens, and credentials.
	 */
	@PostMapping(value = "/imports/har", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
	public BaseResponse<HarImportResultDTO> importHarFile(
			@RequestParam("file") MultipartFile file,
			HttpServletRequest httpRequest) {

		if (file == null || file.isEmpty()) {
			throw new BusinessException("Uploaded HAR file must not be empty.");
		}

		String fileName = file.getOriginalFilename();
		if (fileName != null && !fileName.toLowerCase().endsWith(".har") && !fileName.toLowerCase().endsWith(".json")) {
			throw new BusinessException("Invalid file type: expected a .har or .json file export.");
		}

		// Enforce bounded upload size (max 50MB)
		if (file.getSize() > 50 * 1024 * 1024L) {
			throw new BusinessException("File size exceeds maximum permitted limit (50MB).");
		}

		try (InputStream inputStream = file.getInputStream()) {
			HarImportResultDTO result = catalogService.importHar(inputStream, fileName);

			auditLogService.record(0L, "ADMIN", "IMPORT_HAR_FILE", "API_ENDPOINT_CATALOG",
					null, "Imported HAR: " + fileName + ", matches: " + result.getMatchingRequestsFound(),
					getClientIp(httpRequest));

			return BaseResponse.ok(result);
		} catch (Exception e) {
			log.error("Failed to import HAR file: {}", e.getMessage(), e);
			throw new BusinessException("Failed to process HAR file: " + e.getMessage());
		}
	}

	/**
	 * Runs a controlled validation probe against a discovered endpoint.
	 * Requires operator approval for unverified endpoints.
	 */
	@PostMapping("/endpoints/{id}/validate")
	public BaseResponse<ValidationResultDTO> validateEndpoint(
			@PathVariable String id,
			@RequestBody(required = false) ValidateEndpointRequest request,
			HttpServletRequest httpRequest) {

		log.info("Admin requested validation for endpoint ID: {}", id);
		ValidationResultDTO result = validatorService.validateEndpoint(id, request != null ? request : new ValidateEndpointRequest());

		auditLogService.record(0L, "ADMIN", "VALIDATE_ENDPOINT", "API_ENDPOINT_CATALOG",
				null, "Validated endpoint " + id + ": " + result.getStatus(), getClientIp(httpRequest));

		return BaseResponse.ok(result);
	}

	/**
	 * Lists detected change events across endpoints.
	 */
	@GetMapping("/changes")
	public BaseResponse<Page<EndpointChangeEventDTO>> listChanges(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "20") long size,
			@RequestParam(required = false) String endpointId,
			@RequestParam(required = false) String changeType) {

		Page<EndpointChangeEventDTO> changes = catalogService.listChanges(page, size, endpointId, changeType);
		return BaseResponse.ok(changes);
	}

	private String getClientIp(HttpServletRequest request) {
		if (request == null) return "127.0.0.1";
		String forwarded = request.getHeader("X-Forwarded-For");
		return (forwarded != null && !forwarded.isBlank()) ? forwarded.split(",")[0].trim() : request.getRemoteAddr();
	}
}
