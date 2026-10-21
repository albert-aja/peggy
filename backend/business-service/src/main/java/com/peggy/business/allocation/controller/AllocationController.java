package com.peggy.business.allocation.controller;

import com.peggy.business.allocation.converter.AllocationConverter;
import com.peggy.business.allocation.dto.AllocationDTO;
import com.peggy.business.allocation.entity.Allocation;
import com.peggy.business.allocation.service.AllocationService;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.subpocket.entity.Subpocket;
import com.peggy.business.subpocket.service.SubpocketService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Allocation envelope endpoints, scoped to subpockets owned by caller identified by {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/allocations")
@RequiredArgsConstructor
public class AllocationController {

	private final AllocationService allocationService;
	private final SubpocketService subpocketService;
	private final PocketService pocketService;
	private final AllocationConverter allocationConverter;

	@GetMapping
	public BaseResponse<List<AllocationDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam Long subpocketId) {
		requireSubpocketOwned(userId, subpocketId);
		List<Allocation> list = allocationService.listBySubpocketId(subpocketId);
		return BaseResponse.ok(list.stream().map(allocationConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<AllocationDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		Allocation entity = requireAllocationOwned(userId, id);
		return BaseResponse.ok(allocationConverter.toDto(entity));
	}

	@PostMapping
	public BaseResponse<AllocationDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody AllocationDTO dto) {
		requireSubpocketOwned(userId, dto.getSubpocketId());
		dto.setId(null);
		dto.setCreatedBy(userId);
		Allocation entity = allocationConverter.toEntity(dto);
		allocationService.save(entity);
		return BaseResponse.ok(allocationConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<AllocationDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody AllocationDTO dto) {
		requireAllocationOwned(userId, id);
		requireSubpocketOwned(userId, dto.getSubpocketId());
		dto.setId(id);
		Allocation entity = allocationConverter.toEntity(dto);
		allocationService.updateById(entity);
		return BaseResponse.ok(allocationConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireAllocationOwned(userId, id);
		allocationService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Subpocket requireSubpocketOwned(Long userId, Long subpocketId) {
		Subpocket subpocket = subpocketService.getById(subpocketId);
		if (subpocket == null) {
			throw new BusinessException("SUBPOCKET_NOT_FOUND", "Subpocket not found: " + subpocketId);
		}
		Pocket pocket = pocketService.getById(subpocket.getPocketId());
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + subpocket.getPocketId());
		}
		return subpocket;
	}

	private Allocation requireAllocationOwned(Long userId, Long id) {
		Allocation entity = allocationService.getById(id);
		if (entity == null) {
			throw new BusinessException("ALLOCATION_NOT_FOUND", "Allocation not found: " + id);
		}
		requireSubpocketOwned(userId, entity.getSubpocketId());
		return entity;
	}
}
