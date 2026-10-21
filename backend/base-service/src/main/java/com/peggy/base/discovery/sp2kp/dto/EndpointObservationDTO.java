package com.peggy.base.discovery.sp2kp.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class EndpointObservationDTO {
	private String id;
	private String endpointId;
	private String discoveryRunId;
	private String observationType;
	private LocalDateTime observedAt;
	private Integer httpStatus;
	private String responseContentType;
	private Long responseSizeBytes;
	private String evidenceSummary;
	private String sanitizedError;
	private String metadata;
}
