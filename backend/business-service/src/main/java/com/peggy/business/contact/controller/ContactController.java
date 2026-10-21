package com.peggy.business.contact.controller;

import com.peggy.business.contact.dto.ContactDTO;
import com.peggy.business.contact.dto.ContactRequestInput;
import com.peggy.business.contact.dto.InviteCandidateDTO;
import com.peggy.business.contact.service.ContactService;
import com.peggy.business.contact.service.InvitePickerService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Endpoints for user contacts, recent interaction candidates, and relationship management.
 */
@RestController
@RequestMapping("/api/contacts")
@RequiredArgsConstructor
public class ContactController {

	private final ContactService contactService;
	private final InvitePickerService invitePickerService;

	@PostMapping("/request")
	public BaseResponse<ContactDTO> sendRequest(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody ContactRequestInput input) {
		return BaseResponse.ok(contactService.sendRequest(userId, input));
	}

	@PostMapping
	public BaseResponse<ContactDTO> sendRequestAlternative(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody ContactRequestInput input) {
		return BaseResponse.ok(contactService.sendRequest(userId, input));
	}

	@GetMapping
	public BaseResponse<List<ContactDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "status", required = false) String status,
			@RequestParam(value = "type", required = false) String type) {
		return BaseResponse.ok(contactService.listContacts(userId, status, type));
	}

	@PutMapping("/{id}/accept")
	public BaseResponse<ContactDTO> acceptRequest(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable("id") Long id) {
		return BaseResponse.ok(contactService.acceptRequest(userId, id));
	}

	@PutMapping("/{id}/reject")
	public BaseResponse<Void> rejectRequest(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable("id") Long id) {
		contactService.rejectRequest(userId, id);
		return BaseResponse.ok(null);
	}

	@DeleteMapping("/{id}/cancel")
	public BaseResponse<Void> cancelRequest(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable("id") Long id) {
		contactService.cancelRequest(userId, id);
		return BaseResponse.ok(null);
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> removeContact(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable("id") Long id) {
		contactService.removeContact(userId, id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/block")
	public BaseResponse<Void> blockUser(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam("targetUserId") Long targetUserId) {
		contactService.blockUser(userId, targetUserId);
		return BaseResponse.ok(null);
	}

	@PostMapping("/unblock")
	public BaseResponse<Void> unblockUser(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam("targetUserId") Long targetUserId) {
		contactService.unblockUser(userId, targetUserId);
		return BaseResponse.ok(null);
	}

	@GetMapping("/invite-picker")
	public BaseResponse<List<InviteCandidateDTO>> getInviteCandidates(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "query", required = false) String query,
			@RequestParam(value = "pocketId", required = false) Long pocketId,
			@RequestParam(value = "page", defaultValue = "1") int page,
			@RequestParam(value = "limit", defaultValue = "20") int limit) {
		return BaseResponse.ok(invitePickerService.getCandidates(userId, query, pocketId, page, limit));
	}
}
