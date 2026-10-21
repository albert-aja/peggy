package com.peggy.business.subpocket.controller;

import com.peggy.business.allocation.entity.Allocation;
import com.peggy.business.allocation.service.AllocationService;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.subpocket.converter.SubpocketConverter;
import com.peggy.business.subpocket.dto.SubpocketDTO;
import com.peggy.business.subpocket.entity.Subpocket;
import com.peggy.business.subpocket.service.SubpocketService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;

/**
 * Subpocket endpoints, scoped to pockets owned by caller identified by {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/subpockets")
@RequiredArgsConstructor
public class SubpocketController {

	private final SubpocketService subpocketService;
	private final PocketService pocketService;
	private final AllocationService allocationService;
	private final SubpocketConverter subpocketConverter;

	@GetMapping
	public BaseResponse<List<SubpocketDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam Long pocketId) {
		requirePocketOwned(userId, pocketId);
		List<Subpocket> list = subpocketService.listByPocketId(pocketId);
		return BaseResponse.ok(list.stream().map(subpocketConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<SubpocketDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		Subpocket entity = requireSubpocketOwned(userId, id);
		return BaseResponse.ok(subpocketConverter.toDto(entity));
	}

	@PostMapping
	public BaseResponse<SubpocketDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody SubpocketDTO dto) {
		requirePocketOwned(userId, dto.getPocketId());
		dto.setId(null);
		dto.setCreatedBy(userId);
		if (dto.getBalance() == null) {
			dto.setBalance(BigDecimal.ZERO);
		}
		Subpocket entity = subpocketConverter.toEntity(dto);
		subpocketService.save(entity);
		return BaseResponse.ok(subpocketConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<SubpocketDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody SubpocketDTO dto) {
		requireSubpocketOwned(userId, id);
		requirePocketOwned(userId, dto.getPocketId());
		dto.setId(id);
		Subpocket entity = subpocketConverter.toEntity(dto);
		subpocketService.updateById(entity);
		return BaseResponse.ok(subpocketConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireSubpocketOwned(userId, id);
		subpocketService.removeById(id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/{id}/allocate")
	@Transactional
	public BaseResponse<SubpocketDTO> allocate(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@RequestBody AllocationRequest request) {
		if (request.getAmount() == null || request.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
			throw new BusinessException("INVALID_AMOUNT", "Allocation amount must be greater than zero");
		}
		Subpocket subpocket = requireSubpocketOwned(userId, id);
		Pocket pocket = pocketService.getById(subpocket.getPocketId());

		BigDecimal pocketBal = pocket.getBalance() != null ? pocket.getBalance() : BigDecimal.ZERO;
		if (pocketBal.compareTo(request.getAmount()) < 0) {
			throw new BusinessException("INSUFFICIENT_FUNDS", "Insufficient balance in master pocket to allocate");
		}

		pocket.setBalance(pocketBal.subtract(request.getAmount()));
		pocketService.updateById(pocket);

		BigDecimal subBal = subpocket.getBalance() != null ? subpocket.getBalance() : BigDecimal.ZERO;
		subpocket.setBalance(subBal.add(request.getAmount()));
		subpocketService.updateById(subpocket);

		Allocation alloc = new Allocation();
		alloc.setSubpocketId(id);
		alloc.setName("Allocated Funds");
		alloc.setType("unassigned");
		alloc.setBalance(request.getAmount());
		alloc.setCreatedBy(userId);
		allocationService.save(alloc);

		return BaseResponse.ok(subpocketConverter.toDto(subpocket));
	}

	@PostMapping("/{id}/deallocate")
	@Transactional
	public BaseResponse<SubpocketDTO> deallocate(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@RequestBody AllocationRequest request) {
		if (request.getAmount() == null || request.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
			throw new BusinessException("INVALID_AMOUNT", "Deallocation amount must be greater than zero");
		}
		Subpocket subpocket = requireSubpocketOwned(userId, id);
		Pocket pocket = pocketService.getById(subpocket.getPocketId());

		BigDecimal subBal = subpocket.getBalance() != null ? subpocket.getBalance() : BigDecimal.ZERO;
		if (subBal.compareTo(request.getAmount()) < 0) {
			throw new BusinessException("INSUFFICIENT_FUNDS", "Insufficient balance in subpocket to deallocate");
		}

		subpocket.setBalance(subBal.subtract(request.getAmount()));
		subpocketService.updateById(subpocket);

		BigDecimal pocketBal = pocket.getBalance() != null ? pocket.getBalance() : BigDecimal.ZERO;
		pocket.setBalance(pocketBal.add(request.getAmount()));
		pocketService.updateById(pocket);

		return BaseResponse.ok(subpocketConverter.toDto(subpocket));
	}

	private Pocket requirePocketOwned(Long userId, Long pocketId) {
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned: " + pocketId);
		}
		return pocket;
	}

	private Subpocket requireSubpocketOwned(Long userId, Long id) {
		Subpocket subpocket = subpocketService.getById(id);
		if (subpocket == null) {
			throw new BusinessException("SUBPOCKET_NOT_FOUND", "Subpocket not found: " + id);
		}
		requirePocketOwned(userId, subpocket.getPocketId());
		return subpocket;
	}

	@Data
	public static class AllocationRequest {
		private BigDecimal amount;
	}
}
