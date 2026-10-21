package com.peggy.business.transfer.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

/**
 * Movement of money between two pockets.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("transfers")
public class Transfer extends BaseEntity {

	private Long userId;
	private Long fromPocketId;
	private Long toPocketId;
	private BigDecimal amount;
	private String description;
}
