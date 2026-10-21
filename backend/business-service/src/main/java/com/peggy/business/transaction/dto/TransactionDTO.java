package com.peggy.business.transaction.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Data transfer object for {@code Transaction} entity.
 */
@Data
public class TransactionDTO {

	private Long id;
	private Long userId;

	@NotNull
	private Long pocketId;

	@NotNull
	private BigDecimal amount;

	@NotBlank
	private String type;

	private String status;
	private String source;
	private String merchantName;
	private String merchantNormalized;
	private Long categoryId;
	private Long entityId;
	private BigDecimal confidenceScore;
	private String metadata;
	private String executionKey;
	private String clientId;
	private Integer version;
	private LocalDateTime transactionTime;
	private LocalDateTime completedAt;
}
