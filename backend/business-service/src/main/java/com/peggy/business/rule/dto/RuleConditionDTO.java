package com.peggy.business.rule.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.time.LocalDateTime;

@Data
public class RuleConditionDTO {

	private Long id;

	@NotNull(message = "ruleId is required")
	private Long ruleId;

	@NotBlank(message = "field is required")
	private String field;

	@NotBlank(message = "operator is required")
	private String operator;

	private String value;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
