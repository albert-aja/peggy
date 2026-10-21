package com.peggy.business.contact.service;

import com.peggy.business.contact.dto.InviteCandidateDTO;

import java.util.List;

public interface InvitePickerService {

	/**
	 * Returns deduplicated, scored, and ranked candidate invitees for a user,
	 * optionally scoped to a shared pocket to exclude existing members and pending invitees.
	 */
	List<InviteCandidateDTO> getCandidates(Long userId, String query, Long pocketId, int page, int limit);
}
