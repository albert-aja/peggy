package com.peggy.business.recurring.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Data transfer object for {@code ExecutionLog} entity.
 */
@Data
public class ExecutionLogDTO {

	private Long id;
	private Long userId;

	@NotBlank
	private String executionType;

	private Long referenceId;
	private String executionKey;

	@NotBlank
	private String status;

	private String metadata;
	private LocalDateTime executedAt;
}
