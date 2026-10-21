package com.peggy.business.pocket.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AdminPocketSummaryDTO {
	private Long id;
	private Long userId;
	private String ownerName;
	private String ownerEmail;
	private String name;
	private String type;
	private BigDecimal balance;
	private String currency;
	private int memberCount;
	private int activityCount;
	private String status; // ACTIVE, FROZEN, ARCHIVED
	private LocalDateTime createTime;
}
