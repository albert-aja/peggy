package com.peggy.business.email.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CategorySpendDTO {

	private String categoryName;
	private BigDecimal amount;
	private BigDecimal percentage;
	private Integer transactionCount;
}
