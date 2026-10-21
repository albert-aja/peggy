package com.peggy.business.contact.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request payload for sending a contact request.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ContactRequestInput {

	private Long targetUserId;

	/**
	 * Flexible identifier: can be a user code (e.g. "US-100", "USER-100"),
	 * an email ("user@example.com"), or a numeric user ID string ("100").
	 */
	private String identifier;
}
