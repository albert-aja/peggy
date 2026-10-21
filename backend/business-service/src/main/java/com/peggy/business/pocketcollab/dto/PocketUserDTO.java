package com.peggy.business.pocketcollab.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.time.LocalDateTime;

@Data
public class PocketUserDTO {

	private Long id;

	@NotNull(message = "userId is required")
	private Long userId;

	@NotNull(message = "pocketId is required")
	private Long pocketId;

	@NotNull(message = "roleId is required")
	private Long roleId;

	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
