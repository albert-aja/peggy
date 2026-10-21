package com.peggy.business.transaction.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Join entity attaching a {@code Tag} to a {@code Transaction}.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("transaction_tags")
public class TransactionTag extends BaseEntity {

	private Long transactionId;
	private Long tagId;
}
