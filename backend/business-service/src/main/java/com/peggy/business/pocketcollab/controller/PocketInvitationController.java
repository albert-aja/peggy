package com.peggy.business.pocketcollab.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.converter.PocketInvitationConverter;
import com.peggy.business.pocketcollab.dto.PocketInvitationDTO;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.service.PocketInvitationNotificationHelper;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Pocket invitation endpoints, allowing users to invite, accept, reject, cancel, and query pocket sharing invitations.
 */
@RestController
@RequestMapping("/api/pocket-invitations")
@RequiredArgsConstructor
public class PocketInvitationController {

	private final PocketInvitationService pocketInvitationService;
	private final PocketService pocketService;
	private final PocketInvitationConverter pocketInvitationConverter;
	private final PocketInvitationNotificationHelper notificationHelper;

	@GetMapping("/received")
	public BaseResponse<List<PocketInvitationDTO>> listReceived(@RequestHeader("X-User-Id") Long userId) {
		List<PocketInvitation> list = pocketInvitationService.listByInvitedUserId(userId);
		return BaseResponse.ok(list.stream().map(pocketInvitationConverter::toDto).toList());
	}

	@GetMapping("/sent")
	public BaseResponse<List<PocketInvitationDTO>> listSent(@RequestHeader("X-User-Id") Long userId) {
		List<PocketInvitation> list = pocketInvitationService.listByInvitedBy(userId);
		return BaseResponse.ok(list.stream().map(pocketInvitationConverter::toDto).toList());
	}

	@GetMapping("/pocket/{pocketId}")
	public BaseResponse<List<PocketInvitationDTO>> listByPocket(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long pocketId) {
		List<PocketInvitation> list = pocketInvitationService.listByPocketId(userId, pocketId);
		return BaseResponse.ok(list.stream().map(pocketInvitationConverter::toDto).toList());
	}

	@GetMapping
	public BaseResponse<List<PocketInvitationDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "pocketId", required = false) Long pocketId) {
		if (pocketId != null) {
			List<PocketInvitation> list = pocketInvitationService.listByPocketId(userId, pocketId);
			return BaseResponse.ok(list.stream().map(pocketInvitationConverter::toDto).toList());
		}
		// Default to received invitations
		List<PocketInvitation> list = pocketInvitationService.listByInvitedUserId(userId);
		return BaseResponse.ok(list.stream().map(pocketInvitationConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<PocketInvitationDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		PocketInvitation entity = pocketInvitationService.getInvitationById(userId, id);
		return BaseResponse.ok(pocketInvitationConverter.toDto(entity));
	}

	@PostMapping
	public BaseResponse<PocketInvitationDTO> invite(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody PocketInvitationDTO dto) {
		Pocket pocket = requirePocketOwned(userId, dto.getPocketId());
		if (userId.equals(dto.getInvitedUserId())) {
			throw new BusinessException("CANNOT_INVITE_SELF", "Creator cannot invite themselves");
		}
		dto.setId(null);
		dto.setInvitedBy(userId);
		if (dto.getStatus() == null) {
			dto.setStatus("pending");
		}
		if (dto.getExpiresAt() == null) {
			dto.setExpiresAt(LocalDateTime.now().plusDays(7));
		}
		PocketInvitation entity = pocketInvitationConverter.toEntity(dto);
		pocketInvitationService.save(entity);

		notificationHelper.notifyInvitationCreated(
				entity.getInvitedUserId(),
				pocket.getName() != null ? pocket.getName() : "Shared Pocket",
				entity.getPocketId(),
				entity.getId()
		);

		return BaseResponse.ok(pocketInvitationConverter.toDto(entity));
	}

	@PostMapping("/{id}/accept")
	public BaseResponse<PocketInvitationDTO> accept(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		PocketInvitation accepted = pocketInvitationService.acceptInvitation(userId, id);
		return BaseResponse.ok(pocketInvitationConverter.toDto(accepted));
	}

	@PutMapping("/{id}/accept")
	public BaseResponse<PocketInvitationDTO> acceptPut(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return accept(userId, id);
	}

	@PostMapping("/{id}/reject")
	public BaseResponse<PocketInvitationDTO> reject(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		PocketInvitation rejected = pocketInvitationService.rejectInvitation(userId, id);
		return BaseResponse.ok(pocketInvitationConverter.toDto(rejected));
	}

	@PutMapping("/{id}/reject")
	public BaseResponse<PocketInvitationDTO> rejectPut(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return reject(userId, id);
	}

	@PostMapping("/{id}/cancel")
	public BaseResponse<PocketInvitationDTO> cancel(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		PocketInvitation cancelled = pocketInvitationService.cancelInvitation(userId, id);
		return BaseResponse.ok(pocketInvitationConverter.toDto(cancelled));
	}

	@PutMapping("/{id}/cancel")
	public BaseResponse<PocketInvitationDTO> cancelPut(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return cancel(userId, id);
	}

	@DeleteMapping("/{id}")
	public BaseResponse<PocketInvitationDTO> cancelDelete(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return cancel(userId, id);
	}

	private Pocket requirePocketOwned(Long userId, Long pocketId) {
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + pocketId);
		}
		return pocket;
	}
}
