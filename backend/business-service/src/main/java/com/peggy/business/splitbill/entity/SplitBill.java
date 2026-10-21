package com.peggy.business.splitbill.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

/**
 * A bill shared and split among multiple participants.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("split_bills")
public class SplitBill extends BaseEntity {

	private Long ownerId;
	private BigDecimal totalAmount;
	private String description;
	private String status;
}
