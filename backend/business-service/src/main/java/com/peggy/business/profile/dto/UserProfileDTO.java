package com.peggy.business.profile.dto;

import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
public class UserProfileDTO {

	private Long id;
	private Long userId;
	private BigDecimal disciplineScore;
	private BigDecimal impulsivenessScore;
	private BigDecimal consistencyScore;
	private String timezone;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
