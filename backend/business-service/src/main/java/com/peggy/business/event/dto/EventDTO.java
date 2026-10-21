package com.peggy.business.event.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.time.LocalDateTime;

@Data
public class EventDTO {

	private Long id;
	private Long userId;

	@NotBlank(message = "type is required")
	private String type;

	private Long referenceId;
	private String metadata;
	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
