package com.peggy.business.merchantpreference.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
public class MerchantPreferenceDTO {

	private Long id;
	private Long userId;

	@NotBlank(message = "merchantNormalized is required")
	private String merchantNormalized;

	@NotNull(message = "preferredPocketId is required")
	private Long preferredPocketId;

	private Integer usageCount;
	private BigDecimal confidenceScore;
	private LocalDateTime lastUsedAt;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
