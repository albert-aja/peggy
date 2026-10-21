package com.peggy.business.pocketcollab.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.converter.PocketUserConverter;
import com.peggy.business.pocketcollab.dto.PocketUserDTO;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.service.PocketUserService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Pocket user / member endpoints, managing shared pocket collaborators.
 */
@RestController
@RequestMapping("/api/pocket-users")
@RequiredArgsConstructor
public class PocketUserController {

	private final PocketUserService pocketUserService;
	private final PocketService pocketService;
	private final PocketUserConverter pocketUserConverter;

	@GetMapping
	public BaseResponse<List<PocketUserDTO>> listByPocket(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam Long pocketId) {
		requirePocketAccess(userId, pocketId);
		List<PocketUser> list = pocketUserService.listByPocketId(pocketId);
		return BaseResponse.ok(list.stream().map(pocketUserConverter::toDto).toList());
	}

	@GetMapping("/my-memberships")
	public BaseResponse<List<PocketUserDTO>> listMyMemberships(@RequestHeader("X-User-Id") Long userId) {
		List<PocketUser> list = pocketUserService.listByUserId(userId);
		return BaseResponse.ok(list.stream().map(pocketUserConverter::toDto).toList());
	}

	@PostMapping
	public BaseResponse<PocketUserDTO> addMember(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody PocketUserDTO dto) {
		requirePocketOwned(userId, dto.getPocketId());
		dto.setId(null);
		PocketUser entity = pocketUserConverter.toEntity(dto);
		pocketUserService.save(entity);
		return BaseResponse.ok(pocketUserConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> removeMember(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		PocketUser entity = pocketUserService.getById(id);
		if (entity == null) {
			throw new BusinessException("MEMBER_NOT_FOUND", "Pocket member not found: " + id);
		}
		// Owner of pocket or the member themselves can remove
		Pocket pocket = pocketService.getById(entity.getPocketId());
		if (pocket == null || (!pocket.getUserId().equals(userId) && !entity.getUserId().equals(userId))) {
			throw new BusinessException("NOT_AUTHORIZED", "Not authorized to remove this member");
		}
		pocketUserService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Pocket requirePocketOwned(Long userId, Long pocketId) {
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + pocketId);
		}
		return pocket;
	}

	private void requirePocketAccess(Long userId, Long pocketId) {
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found: " + pocketId);
		}
		if (pocket.getUserId().equals(userId)) {
			return;
		}
		List<PocketUser> memberships = pocketUserService.listByPocketId(pocketId);
		boolean isMember = memberships.stream().anyMatch(m -> m.getUserId().equals(userId));
		if (!isMember) {
			throw new BusinessException("NOT_AUTHORIZED", "No access to this pocket: " + pocketId);
		}
	}
}
