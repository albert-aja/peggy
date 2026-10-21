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
public class DiscoveryRunDTO {
	private String id;
	private LocalDateTime startedAt;
	private LocalDateTime completedAt;
	private String status;
	private Integer assetsScanned;
	private Integer candidatesFound;
	private Integer endpointsVerified;
	private Integer errorCount;
	private String summary;
	private String metadata;
	private List<EndpointObservationDTO> observations;
}
