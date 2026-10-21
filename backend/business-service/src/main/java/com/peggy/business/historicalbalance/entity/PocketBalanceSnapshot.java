package com.peggy.business.historicalbalance.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * End-of-day balance snapshot for a pocket serving as a fast performance checkpoint.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_balance_snapshots")
public class PocketBalanceSnapshot extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private LocalDate snapshotDate;
	private BigDecimal balance;
	private String currency;
	private Integer isStale;
	private LocalDateTime reconstructedAt;
}
