package com.peggy.base.user.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * Registered app user (profile data - actual login credentials live in {@code Auth}).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("users")
public class User extends BaseEntity {

	private String email;
	private String pinHash;
	private Boolean biometricEnabled;
	private LocalDateTime lastLoginAt;
}
