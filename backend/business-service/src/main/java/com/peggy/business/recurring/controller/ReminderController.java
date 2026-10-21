package com.peggy.business.recurring.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.recurring.converter.ReminderConverter;
import com.peggy.business.recurring.dto.ReminderDTO;
import com.peggy.business.recurring.entity.Reminder;
import com.peggy.business.recurring.service.ReminderService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Reminder endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/reminders")
@RequiredArgsConstructor
public class ReminderController {

	private final ReminderService reminderService;
	private final ReminderConverter reminderConverter;

	@GetMapping
	public BaseResponse<List<ReminderDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(reminderService.listByUserId(userId).stream().map(reminderConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<ReminderDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(reminderConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<ReminderDTO> create(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody ReminderDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		if (dto.getIsTriggered() == null) {
			dto.setIsTriggered(false);
		}
		Reminder entity = reminderConverter.toEntity(dto);
		reminderService.save(entity);
		return BaseResponse.ok(reminderConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		reminderService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Reminder requireOwned(Long userId, Long id) {
		Reminder entity = reminderService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("REMINDER_NOT_FOUND", "Reminder not found: " + id);
		}
		return entity;
	}
}
