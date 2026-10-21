package com.peggy.business.transfer.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.transfer.converter.TransferConverter;
import com.peggy.business.transfer.dto.TransferDTO;
import com.peggy.business.transfer.entity.Transfer;
import com.peggy.business.transfer.service.TransferService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Transfer endpoints, scoped to caller identified by trusted {@code X-User-Id}.
 * Executes atomic transfers between pockets owned by the user.
 */
@RestController
@RequestMapping("/api/transfers")
@RequiredArgsConstructor
public class TransferController {

	private final TransferService transferService;
	private final TransferConverter transferConverter;

	@GetMapping
	public BaseResponse<List<TransferDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		List<Transfer> list = transferService.listByUserId(userId);
		return BaseResponse.ok(list.stream().map(transferConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<TransferDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(transferConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<TransferDTO> executeTransfer(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody TransferDTO dto) {
		Transfer entity = transferConverter.toEntity(dto);
		Transfer executed = transferService.executeTransfer(userId, entity);
		return BaseResponse.ok(transferConverter.toDto(executed));
	}

	private Transfer requireOwned(Long userId, Long id) {
		Transfer entity = transferService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("TRANSFER_NOT_FOUND", "Transfer not found: " + id);
		}
		return entity;
	}
}
