package com.peggy.business.pocketcollab.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.converter.PocketRoleConverter;
import com.peggy.business.pocketcollab.dto.PocketRoleDTO;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.service.PocketRoleService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Pocket role endpoints, scoped to pockets owned by caller identified by {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/pocket-roles")
@RequiredArgsConstructor
public class PocketRoleController {

	private final PocketRoleService pocketRoleService;
	private final PocketService pocketService;
	private final PocketRoleConverter pocketRoleConverter;

	@GetMapping
	public BaseResponse<List<PocketRoleDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam Long pocketId) {
		requirePocketOwned(userId, pocketId);
		List<PocketRole> list = pocketRoleService.listByPocketId(pocketId);
		return BaseResponse.ok(list.stream().map(pocketRoleConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<PocketRoleDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		PocketRole entity = requireRoleOwned(userId, id);
		return BaseResponse.ok(pocketRoleConverter.toDto(entity));
	}

	@PostMapping
	public BaseResponse<PocketRoleDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody PocketRoleDTO dto) {
		requirePocketOwned(userId, dto.getPocketId());
		dto.setId(null);
		PocketRole entity = pocketRoleConverter.toEntity(dto);
		pocketRoleService.save(entity);
		return BaseResponse.ok(pocketRoleConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<PocketRoleDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody PocketRoleDTO dto) {
		requireRoleOwned(userId, id);
		requirePocketOwned(userId, dto.getPocketId());
		dto.setId(id);
		PocketRole entity = pocketRoleConverter.toEntity(dto);
		pocketRoleService.updateById(entity);
		return BaseResponse.ok(pocketRoleConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireRoleOwned(userId, id);
		pocketRoleService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Pocket requirePocketOwned(Long userId, Long pocketId) {
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + pocketId);
		}
		return pocket;
	}

	private PocketRole requireRoleOwned(Long userId, Long id) {
		PocketRole role = pocketRoleService.getById(id);
		if (role == null) {
			throw new BusinessException("POCKET_ROLE_NOT_FOUND", "Pocket role not found: " + id);
		}
		requirePocketOwned(userId, role.getPocketId());
		return role;
	}
}
