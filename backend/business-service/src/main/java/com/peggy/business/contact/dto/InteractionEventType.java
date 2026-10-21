package com.peggy.business.contact.dto;

import lombok.Getter;

/**
 * Event types for user interactions and their configurable weights.
 */
@Getter
public enum InteractionEventType {

	CONTACT_REQUEST_SENT("contact.request_sent", 1.0, false),
	CONTACT_REQUEST_ACCEPTED("contact.request_accepted", 5.0, true),
	POCKET_INVITATION_SENT("pocket.invitation_sent", 2.0, false),
	POCKET_INVITATION_ACCEPTED("pocket.invitation_accepted", 3.0, true),
	SHARED_POCKET_ACTIVITY("pocket.activity", 1.5, false),
	COMMENT_POSTED("social.comment", 1.5, false),
	REACTION_POSTED("social.reaction", 1.0, false);

	private final String code;
	private final double defaultWeight;
	private final boolean bidirectional;

	InteractionEventType(String code, double defaultWeight, boolean bidirectional) {
		this.code = code;
		this.defaultWeight = defaultWeight;
		this.bidirectional = bidirectional;
	}
}
