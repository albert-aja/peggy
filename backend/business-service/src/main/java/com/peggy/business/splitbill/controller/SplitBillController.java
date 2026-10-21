package com.peggy.business.splitbill.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.splitbill.converter.SplitBillConverter;
import com.peggy.business.splitbill.dto.SplitBillDTO;
import com.peggy.business.splitbill.entity.SplitBill;
import com.peggy.business.splitbill.service.SplitBillService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Split bill endpoints, scoped to caller identified by trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/split-bills")
@RequiredArgsConstructor
public class SplitBillController {

	private final SplitBillService splitBillService;
	private final SplitBillConverter splitBillConverter;

	@GetMapping
	public BaseResponse<List<SplitBillDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		List<SplitBill> list = splitBillService.listByOwnerId(userId);
		return BaseResponse.ok(list.stream().map(splitBillConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<SplitBillDTO> getById(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(splitBillConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<SplitBillDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody SplitBillDTO dto) {
		dto.setId(null);
		dto.setOwnerId(userId);
		if (dto.getStatus() == null) {
			dto.setStatus("pending");
		}
		SplitBill entity = splitBillConverter.toEntity(dto);
		splitBillService.save(entity);
		return BaseResponse.ok(splitBillConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<SplitBillDTO> update(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@Valid @RequestBody SplitBillDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setOwnerId(userId);
		SplitBill entity = splitBillConverter.toEntity(dto);
		splitBillService.updateById(entity);
		return BaseResponse.ok(splitBillConverter.toDto(entity));
	}

	@PutMapping("/{id}/status")
	public BaseResponse<SplitBillDTO> updateStatus(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id,
			@RequestParam String status) {
		SplitBill updated = splitBillService.updateStatus(userId, id, status);
		return BaseResponse.ok(splitBillConverter.toDto(updated));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		splitBillService.removeById(id);
		return BaseResponse.ok(null);
	}

	private SplitBill requireOwned(Long userId, Long id) {
		SplitBill entity = splitBillService.getById(id);
		if (entity == null || !entity.getOwnerId().equals(userId)) {
			throw new BusinessException("SPLIT_BILL_NOT_FOUND", "Split bill not found: " + id);
		}
		return entity;
	}
}
