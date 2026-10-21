package com.peggy.business.event.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.event.converter.EventConverter;
import com.peggy.business.event.dto.EventDTO;
import com.peggy.business.event.entity.Event;
import com.peggy.business.event.service.EventService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Event endpoints, scoped to caller identified by trusted {@code X-User-Id}.
 */
@RestController
@RequestMapping("/api/events")
@RequiredArgsConstructor
public class EventController {

	private final EventService eventService;
	private final EventConverter eventConverter;

	@GetMapping
	public BaseResponse<List<EventDTO>> list(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false) String type) {
		List<Event> events = type != null
				? eventService.listByUserIdAndType(userId, type)
				: eventService.listByUserId(userId);
		return BaseResponse.ok(events.stream().map(eventConverter::toDto).toList());
	}

	@GetMapping("/{id}")
	public BaseResponse<EventDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(eventConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<EventDTO> create(
			@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody EventDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		Event entity = eventConverter.toEntity(dto);
		eventService.save(entity);
		return BaseResponse.ok(eventConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		eventService.removeById(id);
		return BaseResponse.ok(null);
	}

	private Event requireOwned(Long userId, Long id) {
		Event entity = eventService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("EVENT_NOT_FOUND", "Event not found: " + id);
		}
		return entity;
	}
}
