package com.peggy.base.discovery.sp2kp.converter;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.discovery.sp2kp.dto.*;
import com.peggy.base.discovery.sp2kp.entity.*;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.List;

@Slf4j
@Component
@RequiredArgsConstructor
public class Sp2kpDiscoveryConverter {

	private final ObjectMapper objectMapper;

	public DiscoveryRunDTO toRunDto(ApiDiscoveryRun entity) {
		if (entity == null) return null;
		return DiscoveryRunDTO.builder()
				.id(entity.getId())
				.startedAt(entity.getStartedAt())
				.completedAt(entity.getCompletedAt())
				.status(entity.getStatus())
				.assetsScanned(entity.getAssetsScanned())
				.candidatesFound(entity.getCandidatesFound())
				.endpointsVerified(entity.getEndpointsVerified())
				.errorCount(entity.getErrorCount())
				.summary(entity.getSummary())
				.metadata(entity.getMetadata())
				.build();
	}

	public EndpointCatalogDTO toCatalogDto(ApiEndpointCatalog entity) {
		if (entity == null) return null;
		return EndpointCatalogDTO.builder()
				.id(entity.getId())
				.host(entity.getHost())
				.path(entity.getPath())
				.httpMethod(entity.getHttpMethod())
				.discoverySource(entity.getDiscoverySource())
				.verificationStatus(entity.getVerificationStatus())
				.confidence(entity.getConfidence())
				.firstDiscoveredAt(entity.getFirstDiscoveredAt())
				.lastObservedAt(entity.getLastObservedAt())
				.lastVerifiedAt(entity.getLastVerifiedAt())
				.lastHttpStatus(entity.getLastHttpStatus())
				.requestContentType(entity.getRequestContentType())
				.requestFields(parseJsonList(entity.getRequestFields()))
				.queryParameters(parseJsonList(entity.getQueryParameters()))
				.responseContentType(entity.getResponseContentType())
				.responseSchemaSummary(entity.getResponseSchemaSummary())
				.consecutiveMissingCount(entity.getConsecutiveMissingCount())
				.lifecycleStatus(entity.getLifecycleStatus())
				.notes(entity.getNotes())
				.build();
	}

	public EndpointObservationDTO toObservationDto(ApiEndpointObservation entity) {
		if (entity == null) return null;
		return EndpointObservationDTO.builder()
				.id(entity.getId())
				.endpointId(entity.getEndpointId())
				.discoveryRunId(entity.getDiscoveryRunId())
				.observationType(entity.getObservationType())
				.observedAt(entity.getObservedAt())
				.httpStatus(entity.getHttpStatus())
				.responseContentType(entity.getResponseContentType())
				.responseSizeBytes(entity.getResponseSizeBytes())
				.evidenceSummary(entity.getEvidenceSummary())
				.sanitizedError(entity.getSanitizedError())
				.metadata(entity.getMetadata())
				.build();
	}

	public EndpointChangeEventDTO toChangeEventDto(ApiEndpointChangeEvent entity) {
		if (entity == null) return null;
		return EndpointChangeEventDTO.builder()
				.id(entity.getId())
				.endpointId(entity.getEndpointId())
				.discoveryRunId(entity.getDiscoveryRunId())
				.changeType(entity.getChangeType())
				.previousValue(entity.getPreviousValue())
				.newValue(entity.getNewValue())
				.description(entity.getDescription())
				.createdAt(entity.getCreatedAt())
				.build();
	}

	public List<String> parseJsonList(String json) {
		if (json == null || json.isBlank()) {
			return Collections.emptyList();
		}
		try {
			return objectMapper.readValue(json, new TypeReference<List<String>>() {});
		} catch (Exception e) {
			log.warn("Failed to parse JSON string list: {}", json, e);
			return Collections.emptyList();
		}
	}

	public String toJsonList(List<String> list) {
		if (list == null || list.isEmpty()) {
			return "[]";
		}
		try {
			return objectMapper.writeValueAsString(list);
		} catch (Exception e) {
			log.warn("Failed to serialize string list to JSON", e);
			return "[]";
		}
	}
}
