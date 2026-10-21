package com.peggy.business.contact.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Data transfer object representing a contact relationship for the API.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ContactDTO {

	private Long id;
	private Long contactUserId;
	private String status;
	private Long requestedBy;
	private Boolean isRequester;
	private Long blockedBy;
	private String displayName;
	private String userCode;
	private String email;
	private LocalDateTime createTime;
}
