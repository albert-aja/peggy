package com.peggy.business.contact.controller;

import com.peggy.business.contact.dto.InviteCandidateDTO;
import com.peggy.business.contact.service.InvitePickerService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Pocket-specific invite picker endpoint for shared pocket member selection.
 */
@RestController
@RequestMapping("/api/pockets/invite-picker")
@RequiredArgsConstructor
public class InvitePickerController {

	private final InvitePickerService invitePickerService;

	@GetMapping
	public BaseResponse<List<InviteCandidateDTO>> getCandidates(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "query", required = false) String query,
			@RequestParam(value = "pocketId", required = false) Long pocketId,
			@RequestParam(value = "page", defaultValue = "1") int page,
			@RequestParam(value = "limit", defaultValue = "20") int limit) {
		return BaseResponse.ok(invitePickerService.getCandidates(userId, query, pocketId, page, limit));
	}
}
