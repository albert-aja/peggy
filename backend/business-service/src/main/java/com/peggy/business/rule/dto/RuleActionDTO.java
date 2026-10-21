package com.peggy.business.rule.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.time.LocalDateTime;

@Data
public class RuleActionDTO {

	private Long id;

	@NotNull(message = "ruleId is required")
	private Long ruleId;

	@NotBlank(message = "actionType is required")
	private String actionType;

	private String actionValue;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
