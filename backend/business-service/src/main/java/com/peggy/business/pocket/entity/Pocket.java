package com.peggy.business.pocket.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

/**
 * A pocket (sub-account) that holds a portion of a user's money.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pockets")
public class Pocket extends BaseEntity {

	private Long userId;
	private String name;
	private String type;
	private BigDecimal balance;
	private String currency;
	private Long institutionId;
}
