package com.peggy.business.historicalbalance.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Historical opening balance record establishing an authoritative starting balance
 * and starting date for a pocket.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_opening_balances")
public class PocketOpeningBalance extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private BigDecimal amount;
	private String currency;
	private LocalDate effectiveDate;
	private String notes;
}
