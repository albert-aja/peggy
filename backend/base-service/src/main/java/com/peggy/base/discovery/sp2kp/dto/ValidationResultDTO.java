package com.peggy.base.discovery.sp2kp.dto;

import com.peggy.base.discovery.sp2kp.enums.VerificationStatus;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ValidationResultDTO {
	private String endpointId;
	private String host;
	private String path;
	private String httpMethod;
	private VerificationStatus status;
	private Integer httpStatus;
	private String responseContentType;
	private Long responseSizeBytes;
	private String evidenceSummary;
	private String sanitizedError;
	private LocalDateTime verifiedAt;
}
