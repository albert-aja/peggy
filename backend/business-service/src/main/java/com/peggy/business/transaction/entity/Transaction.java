package com.peggy.business.transaction.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * A single income/expense/transfer record against a pocket.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("transactions")
public class Transaction extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private BigDecimal amount;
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
