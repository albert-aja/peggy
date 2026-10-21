package com.peggy.business.recurring.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Data transfer object for {@code Reminder} entity.
 */
@Data
public class ReminderDTO {

	private Long id;
	private Long userId;

	@NotBlank
	private String referenceType;

	private Long referenceId;
	private LocalDateTime remindAt;
	private Boolean isTriggered;
}
