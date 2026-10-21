package com.peggy.business.rule.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.time.LocalDateTime;

@Data
public class RuleDTO {

	private Long id;
	private Long userId;

	@NotBlank(message = "name is required")
	private String name;

	private Boolean isActive;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
