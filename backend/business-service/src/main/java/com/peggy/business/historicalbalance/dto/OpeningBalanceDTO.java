package com.peggy.business.historicalbalance.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Data transfer object for setting or inspecting a pocket's opening balance.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class OpeningBalanceDTO {

	private Long id;
	private Long userId;
	private Long pocketId;

	@NotNull(message = "Opening balance amount is required")
	private BigDecimal amount;

	private String currency;

	@NotNull(message = "Effective starting date is required")
	@JsonFormat(pattern = "yyyy-MM-dd")
	private LocalDate effectiveDate;

	private String notes;

	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
