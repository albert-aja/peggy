package com.peggy.base.discovery.sp2kp.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.converter.Sp2kpDiscoveryConverter;
import com.peggy.base.discovery.sp2kp.dto.*;
import com.peggy.base.discovery.sp2kp.entity.*;
import com.peggy.base.discovery.sp2kp.enums.*;
import com.peggy.base.discovery.sp2kp.mapper.*;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.InputStream;
import java.time.LocalDateTime;
import java.util.*;

/**
 * Core coordinator for the SP2KP endpoint catalog, discovery executions, change detection, and HAR import.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class Sp2kpCatalogService {

	private final Sp2kpDiscoveryProperties properties;
	private final Sp2kpAssetCrawlerService assetCrawlerService;
	private final Sp2kpJsExtractorService jsExtractorService;
	private final Sp2kpHarImportService harImportService;
	private final Sp2kpCandidateGeneratorService candidateGeneratorService;
	private final Sp2kpEndpointValidatorService validatorService;
	private final Sp2kpDiscoveryConverter converter;

	private final ApiDiscoveryRunMapper runMapper;
	private final ApiDiscoveryAssetMapper assetMapper;
	private final ApiEndpointCatalogMapper catalogMapper;
	private final ApiEndpointObservationMapper observationMapper;
	private final ApiEndpointChangeEventMapper changeEventMapper;

	/**
	 * Executes a passive discovery crawl run.
	 */
	@Transactional
	public DiscoveryRunDTO executeDiscoveryRun(StartRunRequest request) {
		log.info("Starting SP2KP discovery run. Request: {}", request);

		ApiDiscoveryRun run = ApiDiscoveryRun.builder()
				.startedAt(LocalDateTime.now())
				.status(DiscoveryStatus.RUNNING.name())
				.assetsScanned(0)
				.candidatesFound(0)
				.endpointsVerified(0)
				.errorCount(0)
				.summary("Running passive asset discovery")
				.build();
		runMapper.insert(run);

		Set<String> seenEndpointsInThisRun = new HashSet<>();

		try {
			// 1. Crawl frontend assets
			String baseUrl = (request != null && request.getCustomBaseUrl() != null && !request.getCustomBaseUrl().isBlank())
					? request.getCustomBaseUrl()
					: properties.getBaseUrl();

			List<Sp2kpAssetCrawlerService.FetchedAsset> fetchedAssets = assetCrawlerService.crawlAssets(baseUrl);
			run.setAssetsScanned(fetchedAssets.size());

			List<DiscoveredCandidate> allCandidates = new ArrayList<>();

			// 2. Scan JavaScript assets
			for (Sp2kpAssetCrawlerService.FetchedAsset fetched : fetchedAssets) {
				if (fetched.content() != null && !fetched.content().isBlank()) {
					List<DiscoveredCandidate> candidates = jsExtractorService.extractCandidates(
							fetched.asset().getAssetUrl(),
							fetched.content()
					);
					allCandidates.addAll(candidates);
				}
			}

			// 3. Optional Candidate Generation (if requested and enabled)
			boolean allowGeneration = (request != null && request.isRunCandidateGeneration())
					|| properties.isCandidateGenerationEnabled();
			if (allowGeneration) {
				List<String> knownPaths = catalogMapper.selectList(null).stream()
						.map(ApiEndpointCatalog::getPath)
						.toList();
				List<DiscoveredCandidate> generated = candidateGeneratorService.generateCandidates(knownPaths);
				allCandidates.addAll(generated);
			}

			// 4. Catalog candidates and track changes
			int candidatesCount = 0;
			for (DiscoveredCandidate candidate : allCandidates) {
				String key = candidate.getHost() + "::" + candidate.getPath() + "::" + candidate.getHttpMethod();
				seenEndpointsInThisRun.add(key);
				upsertCandidate(candidate, run.getId());
				candidatesCount++;
			}
			run.setCandidatesFound(candidatesCount);

			// 5. Detect missing endpoints (lifecycle tracking)
			detectMissingEndpoints(seenEndpointsInThisRun, run.getId());

			run.setStatus(DiscoveryStatus.COMPLETED.name());
			run.setCompletedAt(LocalDateTime.now());
			run.setSummary(String.format("Successfully scanned %d assets, processed %d endpoint candidates.",
					fetchedAssets.size(), candidatesCount));

		} catch (Exception e) {
			log.error("SP2KP discovery run failed: {}", e.getMessage(), e);
			run.setStatus(DiscoveryStatus.FAILED.name());
			run.setCompletedAt(LocalDateTime.now());
			run.setErrorCount(run.getErrorCount() + 1);
			run.setSummary("Discovery run encountered error: " + e.getMessage());
		}

		runMapper.updateById(run);
		return getRunDetails(run.getId());
	}

	/**
	 * Imports browser DevTools HAR file.
	 */
	@Transactional
	public HarImportResultDTO importHar(InputStream inputStream, String fileName) {
		HarImportResultDTO result = new HarImportResultDTO();
		List<DiscoveredCandidate> candidates = harImportService.parseHarStream(inputStream, fileName, result);

		int added = 0;
		int updated = 0;
		int changeCount = 0;

		for (DiscoveredCandidate candidate : candidates) {
			UpsertResult upsertResult = upsertCandidate(candidate, null);
			if (upsertResult.isCreated()) {
				added++;
			} else {
				updated++;
			}
			changeCount += upsertResult.changesRecorded();
		}

		result.setNewEndpointsAdded(added);
		result.setExistingEndpointsUpdated(updated);
		result.setChangeEventsRecorded(changeCount);

		log.info("HAR import completed for '{}': {} matches, {} added, {} updated",
				fileName, candidates.size(), added, updated);
		return result;
	}

	public record UpsertResult(boolean isCreated, int changesRecorded) {}

	/**
	 * Upserts a candidate into the endpoint catalog, updates observations, and generates change events.
	 */
	@Transactional
	public UpsertResult upsertCandidate(DiscoveredCandidate candidate, String runId) {
		String host = (candidate.getHost() != null && !candidate.getHost().isBlank())
				? candidate.getHost()
				: properties.getApiHost();
		String path = candidate.getPath();
		String method = (candidate.getHttpMethod() != null && !candidate.getHttpMethod().isBlank())
				? candidate.getHttpMethod().toUpperCase()
				: "UNKNOWN";

		ApiEndpointCatalog existing = catalogMapper.selectOne(
				new LambdaQueryWrapper<ApiEndpointCatalog>()
						.eq(ApiEndpointCatalog::getHost, host)
						.eq(ApiEndpointCatalog::getPath, path)
						.eq(ApiEndpointCatalog::getHttpMethod, method)
		);

		int changesRecorded = 0;
		LocalDateTime now = LocalDateTime.now();

		if (existing == null) {
			// New endpoint discovered
			ApiEndpointCatalog newEndpoint = ApiEndpointCatalog.builder()
					.host(host)
					.path(path)
					.httpMethod(method)
					.discoverySource(candidate.getDiscoverySource().name())
					.verificationStatus(VerificationStatus.UNVERIFIED.name())
					.confidence(candidate.getConfidence().name())
					.firstDiscoveredAt(now)
					.lastObservedAt(now)
					.lastHttpStatus(candidate.getHttpStatus())
					.requestContentType(candidate.getRequestContentType())
					.requestFields(converter.toJsonList(candidate.getRequestFields()))
					.queryParameters(converter.toJsonList(candidate.getQueryParameters()))
					.responseContentType(candidate.getResponseContentType())
					.responseSchemaSummary(candidate.getResponseBodySummary())
					.consecutiveMissingCount(0)
					.lifecycleStatus(LifecycleStatus.ACTIVE.name())
					.notes(candidate.getEvidenceSummary())
					.build();

			catalogMapper.insert(newEndpoint);

			// Record change event: NEW_ENDPOINT
			recordChangeEvent(newEndpoint.getId(), runId, ChangeType.NEW_ENDPOINT, null,
					method + " " + path, "Newly discovered API endpoint via " + candidate.getDiscoverySource());
			changesRecorded++;

			// Record observation
			recordObservation(newEndpoint.getId(), runId, candidate, now);

			return new UpsertResult(true, changesRecorded);
		} else {
			// Existing endpoint: detect changes
			existing.setLastObservedAt(now);

			// If it was missing or deprecated, reactivate it
			if (!LifecycleStatus.ACTIVE.name().equals(existing.getLifecycleStatus())) {
				recordChangeEvent(existing.getId(), runId, ChangeType.LIFECYCLE_CHANGE,
						existing.getLifecycleStatus(), LifecycleStatus.ACTIVE.name(), "Endpoint observed again; restored to ACTIVE");
				existing.setLifecycleStatus(LifecycleStatus.ACTIVE.name());
				existing.setConsecutiveMissingCount(0);
				changesRecorded++;
			}

			// Parameter changes
			List<String> existingParams = converter.parseJsonList(existing.getQueryParameters());
			if (hasListChanged(existingParams, candidate.getQueryParameters())) {
				recordChangeEvent(existing.getId(), runId, ChangeType.PARAMETER_CHANGE,
						existing.getQueryParameters(), converter.toJsonList(candidate.getQueryParameters()), "Query parameters updated");
				existing.setQueryParameters(converter.toJsonList(candidate.getQueryParameters()));
				changesRecorded++;
			}

			// Request fields changes
			List<String> existingFields = converter.parseJsonList(existing.getRequestFields());
			if (hasListChanged(existingFields, candidate.getRequestFields())) {
				recordChangeEvent(existing.getId(), runId, ChangeType.PARAMETER_CHANGE,
						existing.getRequestFields(), converter.toJsonList(candidate.getRequestFields()), "Form-data fields updated");
				existing.setRequestFields(converter.toJsonList(candidate.getRequestFields()));
				changesRecorded++;
			}

			// Content type change
			if (candidate.getRequestContentType() != null && !candidate.getRequestContentType().equals(existing.getRequestContentType())) {
				recordChangeEvent(existing.getId(), runId, ChangeType.CONTENT_TYPE_CHANGE,
						existing.getRequestContentType(), candidate.getRequestContentType(), "Request content-type changed");
				existing.setRequestContentType(candidate.getRequestContentType());
				changesRecorded++;
			}

			// Status change
			if (candidate.getHttpStatus() != null && !candidate.getHttpStatus().equals(existing.getLastHttpStatus())) {
				recordChangeEvent(existing.getId(), runId, ChangeType.STATUS_CHANGE,
						String.valueOf(existing.getLastHttpStatus()), String.valueOf(candidate.getHttpStatus()), "HTTP status code changed");
				existing.setLastHttpStatus(candidate.getHttpStatus());
				changesRecorded++;
			}

			// Response schema summary update
			if (candidate.getResponseBodySummary() != null && !candidate.getResponseBodySummary().equals(existing.getResponseSchemaSummary())) {
				recordChangeEvent(existing.getId(), runId, ChangeType.SCHEMA_CHANGE,
						existing.getResponseSchemaSummary(), candidate.getResponseBodySummary(), "Response schema summary updated");
				existing.setResponseSchemaSummary(candidate.getResponseBodySummary());
				changesRecorded++;
			}

			// Upgrade confidence if higher
			if (ConfidenceLevel.HIGH.name().equals(candidate.getConfidence().name())) {
				existing.setConfidence(ConfidenceLevel.HIGH.name());
			}

			catalogMapper.updateById(existing);
			recordObservation(existing.getId(), runId, candidate, now);

			return new UpsertResult(false, changesRecorded);
		}
	}

	private void detectMissingEndpoints(Set<String> seenInThisRun, String runId) {
		List<ApiEndpointCatalog> activeAssetEndpoints = catalogMapper.selectList(
				new LambdaQueryWrapper<ApiEndpointCatalog>()
						.eq(ApiEndpointCatalog::getDiscoverySource, DiscoverySource.FRONTEND_ASSET.name())
						.eq(ApiEndpointCatalog::getLifecycleStatus, LifecycleStatus.ACTIVE.name())
		);

		int threshold = properties.getConsecutiveMissingThreshold();

		for (ApiEndpointCatalog endpoint : activeAssetEndpoints) {
			String key = endpoint.getHost() + "::" + endpoint.getPath() + "::" + endpoint.getHttpMethod();
			if (!seenInThisRun.contains(key)) {
				int missingCount = (endpoint.getConsecutiveMissingCount() != null ? endpoint.getConsecutiveMissingCount() : 0) + 1;
				endpoint.setConsecutiveMissingCount(missingCount);

				if (missingCount >= threshold) {
					endpoint.setLifecycleStatus(LifecycleStatus.MISSING.name());
					recordChangeEvent(endpoint.getId(), runId, ChangeType.REMOVED_ENDPOINT,
							LifecycleStatus.ACTIVE.name(), LifecycleStatus.MISSING.name(),
							"Endpoint absent from frontend assets for " + missingCount + " consecutive runs");
				}
				catalogMapper.updateById(endpoint);
			}
		}
	}

	private void recordObservation(String endpointId, String runId, DiscoveredCandidate candidate, LocalDateTime now) {
		ObservationType obsType = (candidate.getDiscoverySource() == DiscoverySource.HAR_IMPORT)
				? ObservationType.HAR_IMPORT
				: ObservationType.ASSET_SCAN;

		ApiEndpointObservation obs = ApiEndpointObservation.builder()
				.endpointId(endpointId)
				.discoveryRunId(runId)
				.observationType(obsType.name())
				.observedAt(now)
				.httpStatus(candidate.getHttpStatus())
				.responseContentType(candidate.getResponseContentType())
				.responseSizeBytes(candidate.getResponseSizeBytes())
				.evidenceSummary(candidate.getEvidenceSummary() != null ? candidate.getEvidenceSummary() : candidate.getCodeSnippet())
				.build();
		observationMapper.insert(obs);
	}

	private void recordChangeEvent(String endpointId, String runId, ChangeType type, String prev, String next, String desc) {
		ApiEndpointChangeEvent event = ApiEndpointChangeEvent.builder()
				.endpointId(endpointId)
				.discoveryRunId(runId)
				.changeType(type.name())
				.previousValue(prev)
				.newValue(next)
				.description(desc)
				.createdAt(LocalDateTime.now())
				.build();
		changeEventMapper.insert(event);
	}

	private boolean hasListChanged(List<String> list1, List<String> list2) {
		if (list1 == null && list2 == null) return false;
		if (list1 == null || list2 == null) return true;
		if (list2.isEmpty() && !list1.isEmpty()) return false; // do not erase observed fields if new candidate has none
		Set<String> s1 = new HashSet<>(list1);
		Set<String> s2 = new HashSet<>(list2);
		return !s1.containsAll(s2) || !s2.containsAll(s1);
	}

	// =========================================================================
	// Query Methods for REST API
	// =========================================================================

	public Page<DiscoveryRunDTO> listRuns(long page, long size, String status) {
		Page<ApiDiscoveryRun> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<ApiDiscoveryRun> wrapper = new LambdaQueryWrapper<>();
		if (status != null && !status.isBlank()) {
			wrapper.eq(ApiDiscoveryRun::getStatus, status.toUpperCase());
		}
		wrapper.orderByDesc(ApiDiscoveryRun::getStartedAt);

		Page<ApiDiscoveryRun> runPage = runMapper.selectPage(pageParam, wrapper);
		Page<DiscoveryRunDTO> dtoPage = new Page<>(runPage.getCurrent(), runPage.getSize(), runPage.getTotal());
		dtoPage.setRecords(runPage.getRecords().stream().map(converter::toRunDto).toList());
		return dtoPage;
	}

	public DiscoveryRunDTO getRunDetails(String runId) {
		ApiDiscoveryRun run = runMapper.selectById(runId);
		if (run == null) return null;

		DiscoveryRunDTO dto = converter.toRunDto(run);
		List<ApiEndpointObservation> observations = observationMapper.selectList(
				new LambdaQueryWrapper<ApiEndpointObservation>()
						.eq(ApiEndpointObservation::getDiscoveryRunId, runId)
						.orderByDesc(ApiEndpointObservation::getObservedAt)
		);
		dto.setObservations(observations.stream().map(converter::toObservationDto).toList());
		return dto;
	}

	public Page<EndpointCatalogDTO> listEndpoints(long page, long size, String host, String path,
												  String method, String status, String source, String confidence) {
		Page<ApiEndpointCatalog> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<ApiEndpointCatalog> wrapper = new LambdaQueryWrapper<>();

		if (host != null && !host.isBlank()) wrapper.like(ApiEndpointCatalog::getHost, host);
		if (path != null && !path.isBlank()) wrapper.like(ApiEndpointCatalog::getPath, path);
		if (method != null && !method.isBlank()) wrapper.eq(ApiEndpointCatalog::getHttpMethod, method.toUpperCase());
		if (status != null && !status.isBlank()) wrapper.eq(ApiEndpointCatalog::getVerificationStatus, status.toUpperCase());
		if (source != null && !source.isBlank()) wrapper.eq(ApiEndpointCatalog::getDiscoverySource, source.toUpperCase());
		if (confidence != null && !confidence.isBlank()) wrapper.eq(ApiEndpointCatalog::getConfidence, confidence.toUpperCase());

		wrapper.orderByDesc(ApiEndpointCatalog::getLastObservedAt);

		Page<ApiEndpointCatalog> entityPage = catalogMapper.selectPage(pageParam, wrapper);
		Page<EndpointCatalogDTO> dtoPage = new Page<>(entityPage.getCurrent(), entityPage.getSize(), entityPage.getTotal());
		dtoPage.setRecords(entityPage.getRecords().stream().map(converter::toCatalogDto).toList());
		return dtoPage;
	}

	public EndpointCatalogDTO getEndpointDetails(String id) {
		ApiEndpointCatalog endpoint = catalogMapper.selectById(id);
		if (endpoint == null) return null;

		EndpointCatalogDTO dto = converter.toCatalogDto(endpoint);
		List<ApiEndpointObservation> obs = observationMapper.selectList(
				new LambdaQueryWrapper<ApiEndpointObservation>()
						.eq(ApiEndpointObservation::getEndpointId, id)
						.orderByDesc(ApiEndpointObservation::getObservedAt)
		);
		dto.setObservations(obs.stream().map(converter::toObservationDto).toList());
		return dto;
	}

	public Page<EndpointChangeEventDTO> listChanges(long page, long size, String endpointId, String changeType) {
		Page<ApiEndpointChangeEvent> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<ApiEndpointChangeEvent> wrapper = new LambdaQueryWrapper<>();

		if (endpointId != null && !endpointId.isBlank()) wrapper.eq(ApiEndpointChangeEvent::getEndpointId, endpointId);
		if (changeType != null && !changeType.isBlank()) wrapper.eq(ApiEndpointChangeEvent::getChangeType, changeType.toUpperCase());

		wrapper.orderByDesc(ApiEndpointChangeEvent::getCreatedAt);

		Page<ApiEndpointChangeEvent> entityPage = changeEventMapper.selectPage(pageParam, wrapper);
		Page<EndpointChangeEventDTO> dtoPage = new Page<>(entityPage.getCurrent(), entityPage.getSize(), entityPage.getTotal());

		List<EndpointChangeEventDTO> dtos = entityPage.getRecords().stream().map(event -> {
			EndpointChangeEventDTO dto = converter.toChangeEventDto(event);
			ApiEndpointCatalog ep = catalogMapper.selectById(event.getEndpointId());
			if (ep != null) {
				dto.setEndpointPath(ep.getPath());
				dto.setHttpMethod(ep.getHttpMethod());
			}
			return dto;
		}).toList();

		dtoPage.setRecords(dtos);
		return dtoPage;
	}

	/**
	 * Seeds the catalog with the known user-observed endpoint if not already present.
	 */
	@Transactional
	public void seedKnownEndpointIfAbsent() {
		String knownPath = Sp2kpEndpointValidatorService.KNOWN_PERBANDINGAN_HARGA_PATH;
		ApiEndpointCatalog existing = catalogMapper.selectOne(
				new LambdaQueryWrapper<ApiEndpointCatalog>()
						.eq(ApiEndpointCatalog::getHost, properties.getApiHost())
						.eq(ApiEndpointCatalog::getPath, knownPath)
						.eq(ApiEndpointCatalog::getHttpMethod, "POST")
		);

		if (existing == null) {
			log.info("Seeding known SP2KP endpoint into catalog: POST {}", knownPath);
			ApiEndpointCatalog known = ApiEndpointCatalog.builder()
					.host(properties.getApiHost())
					.path(knownPath)
					.httpMethod("POST")
					.discoverySource(DiscoverySource.MANUAL.name())
					.verificationStatus(VerificationStatus.UNVERIFIED.name())
					.confidence(ConfidenceLevel.HIGH.name())
					.firstDiscoveredAt(LocalDateTime.now())
					.lastObservedAt(LocalDateTime.now())
					.requestContentType("multipart/form-data")
					.requestFields(converter.toJsonList(List.of("tanggal", "tanggal_pembanding")))
					.lifecycleStatus(LifecycleStatus.ACTIVE.name())
					.notes("User-observed endpoint for SP2KP commodity price comparison. Requires multipart/form-data with tanggal and tanggal_pembanding.")
					.build();
			catalogMapper.insert(known);
		}
	}
}
