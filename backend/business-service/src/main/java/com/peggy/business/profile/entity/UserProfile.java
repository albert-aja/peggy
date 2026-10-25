package com.peggy.business.profile.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.math.BigDecimal;

/**
 * Psychological/behavioral spending metrics and profile for a user.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("user_profiles")
public class UserProfile extends BaseEntity {

	private Long userId;
	private BigDecimal disciplineScore;
	private BigDecimal impulsivenessScore;
	private BigDecimal consistencyScore;
	private String timezone;
}
