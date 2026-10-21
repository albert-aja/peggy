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
public class EndpointChangeEventDTO {
	private String id;
	private String endpointId;
	private String endpointPath;
	private String httpMethod;
	private String discoveryRunId;
	private String changeType;
	private String previousValue;
	private String newValue;
	private String description;
	private LocalDateTime createdAt;
}
