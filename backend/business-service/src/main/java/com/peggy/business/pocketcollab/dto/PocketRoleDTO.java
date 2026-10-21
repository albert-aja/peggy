package com.peggy.business.pocketcollab.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.time.LocalDateTime;

@Data
public class PocketRoleDTO {

	private Long id;

	@NotNull(message = "pocketId is required")
	private Long pocketId;

	@NotBlank(message = "name is required")
	private String name;

	private Long templateId;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
