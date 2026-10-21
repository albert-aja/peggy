package com.peggy.business.transaction.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * A transaction counterparty (payee/payer), auto-learned from transaction history.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("entities")
public class TransactionEntity extends BaseEntity {

	private Long userId;
	private String name;
	private String normalizedName;
}
