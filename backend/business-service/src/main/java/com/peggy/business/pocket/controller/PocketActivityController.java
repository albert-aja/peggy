package com.peggy.business.pocket.controller;

import com.peggy.business.pocket.dto.*;
import com.peggy.business.pocket.service.PocketActivityService;
import com.peggy.business.pocket.stream.PocketStreamManager;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.util.List;

@RestController
@RequestMapping("/api/pockets")
@RequiredArgsConstructor
public class PocketActivityController {

	private final PocketActivityService pocketActivityService;
	private final PocketStreamManager pocketStreamManager;

	@GetMapping(value = "/{pocketId}/activities/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
	public SseEmitter streamActivities(
			@PathVariable("pocketId") Long pocketId,
			@RequestHeader("X-User-Id") Long userId) {
		return pocketStreamManager.subscribe(pocketId, userId);
	}

	@GetMapping("/{pocketId}/activities")
	public BaseResponse<List<PocketActivityDTO>> listActivities(
			@PathVariable("pocketId") Long pocketId,
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(value = "page", defaultValue = "1") int page,
			@RequestParam(value = "size", defaultValue = "30") int size) {
		List<PocketActivityDTO> list = pocketActivityService.listActivities(pocketId, userId, page, size);
		return BaseResponse.ok(list);
	}

	@PostMapping("/{pocketId}/activities/messages")
	public BaseResponse<PocketActivityDTO> postMessage(
			@PathVariable("pocketId") Long pocketId,
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody PostMessageRequest request) {
		PocketActivityDTO created = pocketActivityService.postMessage(pocketId, userId, request.getContent());
		return BaseResponse.ok(created);
	}

	@PostMapping("/activities/{activityId}/comments")
	public BaseResponse<ActivityCommentDTO> addComment(
			@PathVariable("activityId") Long activityId,
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody PostCommentRequest request) {
		ActivityCommentDTO created = pocketActivityService.addComment(activityId, userId, request.getContent());
		return BaseResponse.ok(created);
	}

	@PostMapping("/activities/{activityId}/reactions")
	public BaseResponse<ActivityReactionDTO> toggleReaction(
			@PathVariable("activityId") Long activityId,
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody ToggleReactionRequest request) {
		ActivityReactionDTO updated = pocketActivityService.toggleReaction(activityId, userId, request.getReactionType());
		return BaseResponse.ok(updated);
	}
}
