package com.peggy.base.discovery.sp2kp.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class EndpointCatalogDTO {
	private String id;
	private String host;
	private String path;
	private String httpMethod;
	private String discoverySource;
	private String verificationStatus;
	private String confidence;
	private LocalDateTime firstDiscoveredAt;
	private LocalDateTime lastObservedAt;
	private LocalDateTime lastVerifiedAt;
	private Integer lastHttpStatus;
	private String requestContentType;
	private List<String> requestFields;
	private List<String> queryParameters;
	private String responseContentType;
	private String responseSchemaSummary;
	private Integer consecutiveMissingCount;
	private String lifecycleStatus;
	private String notes;
	private List<EndpointObservationDTO> observations;
}
