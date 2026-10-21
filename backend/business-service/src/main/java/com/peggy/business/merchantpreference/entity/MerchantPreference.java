package com.peggy.business.merchantpreference.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * User's preferred pocket and learned preference for a normalized merchant.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("merchant_preferences")
public class MerchantPreference extends BaseEntity {

	private Long userId;
	private String merchantNormalized;
	private Long preferredPocketId;
	private Integer usageCount;
	private BigDecimal confidenceScore;
	private LocalDateTime lastUsedAt;
}
