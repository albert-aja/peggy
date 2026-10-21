package com.peggy.business.conversation.controller;

import com.peggy.business.conversation.dto.*;
import com.peggy.business.conversation.service.ConversationService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Endpoints for Pocket Group conversational interactions:
 * Transaction conversations, Pocket discussions, comments, replies, mentions, and reactions.
 */
@RestController
@RequiredArgsConstructor
public class ConversationController {

	private final ConversationService conversationService;

	// ==================== TRANSACTION CONVERSATIONS & REACTIONS ====================

	@GetMapping("/api/transactions/{transactionId}/conversation")
	public BaseResponse<ConversationDTO> getTransactionConversation(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long transactionId
	) {
		ConversationDTO conversation = conversationService.getTransactionConversation(transactionId, userId);
		return BaseResponse.ok(conversation);
	}

	@PostMapping("/api/transactions/{transactionId}/comments")
	public BaseResponse<CommentDTO> addTransactionComment(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long transactionId,
			@Valid @RequestBody PostCommentRequest request
	) {
		CommentDTO created = conversationService.addTransactionComment(transactionId, userId, request);
		return BaseResponse.ok(created);
	}

	@PostMapping("/api/transactions/{transactionId}/reactions")
	public BaseResponse<ReactionSummaryDTO> toggleTransactionReaction(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long transactionId,
			@Valid @RequestBody ToggleReactionRequest request
	) {
		ReactionSummaryDTO summary = conversationService.toggleTransactionReaction(transactionId, userId, request.getReactionType());
		return BaseResponse.ok(summary);
	}

	@GetMapping("/api/transactions/{transactionId}/reactions")
	public BaseResponse<List<ReactionSummaryDTO>> getTransactionReactions(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long transactionId
	) {
		List<ReactionSummaryDTO> list = conversationService.getTransactionReactions(transactionId, userId);
		return BaseResponse.ok(list);
	}

	// ==================== POCKET GROUP DISCUSSIONS ====================

	@GetMapping("/api/pockets/{pocketId}/discussions")
	public BaseResponse<ConversationDTO> getPocketDiscussion(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@RequestParam(value = "page", defaultValue = "1") int page,
			@RequestParam(value = "size", defaultValue = "50") int size
	) {
		ConversationDTO conversation = conversationService.getPocketDiscussion(pocketId, userId, page, size);
		return BaseResponse.ok(conversation);
	}

	@PostMapping("/api/pockets/{pocketId}/discussions")
	public BaseResponse<CommentDTO> postPocketDiscussion(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId,
			@Valid @RequestBody PostCommentRequest request
	) {
		CommentDTO created = conversationService.postPocketDiscussion(pocketId, userId, request);
		return BaseResponse.ok(created);
	}

	@GetMapping("/api/pockets/{pocketId}/members")
	public BaseResponse<List<PocketMemberCandidateDTO>> listPocketMembers(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long pocketId
	) {
		List<PocketMemberCandidateDTO> members = conversationService.listPocketMembers(pocketId, userId);
		return BaseResponse.ok(members);
	}

	// ==================== REPLIES, DELETION, AND COMMENT REACTIONS ====================

	@PostMapping({"/api/comments/{commentId}/replies", "/api/pockets/comments/{commentId}/replies"})
	public BaseResponse<CommentDTO> addReply(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long commentId,
			@Valid @RequestBody PostCommentRequest request
	) {
		CommentDTO created = conversationService.addReply(commentId, userId, request);
		return BaseResponse.ok(created);
	}

	@DeleteMapping({"/api/comments/{commentId}", "/api/pockets/comments/{commentId}"})
	public BaseResponse<Void> deleteComment(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long commentId
	) {
		conversationService.deleteComment(commentId, userId);
		return BaseResponse.ok(null);
	}

	@PostMapping({"/api/comments/{commentId}/reactions", "/api/pockets/comments/{commentId}/reactions"})
	public BaseResponse<ReactionSummaryDTO> toggleCommentReaction(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long commentId,
			@Valid @RequestBody ToggleReactionRequest request
	) {
		ReactionSummaryDTO summary = conversationService.toggleCommentReaction(commentId, userId, request.getReactionType());
		return BaseResponse.ok(summary);
	}
}
