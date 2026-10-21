package com.peggy.business.email.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * User email digest and subscription preferences.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(callSuper = true)
@TableName("user_email_preferences")
public class UserEmailPreference extends BaseEntity {

	private Long userId;
	private String email;
	private Boolean monthlyDigestEnabled;
	private Boolean budgetAlertsEnabled;
	private Boolean billRemindersEnabled;
	private String preferredCurrency;
	private LocalDateTime lastDigestSentAt;
}
