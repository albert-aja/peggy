package com.peggy.business.email.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class EmailSendResultDTO {

	private Boolean success;
	private String message;
	private String recipientEmail;
	private String subject;
	private String executionKey;
	private Boolean isSimulated;
	private LocalDateTime sentAt;
}
