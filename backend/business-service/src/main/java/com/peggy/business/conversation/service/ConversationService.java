package com.peggy.business.conversation.service;

import com.peggy.business.conversation.dto.*;

import java.util.List;

/**
 * Service for Pocket Group conversational interactions:
 * comments, 1-level replies, structured mentions, reactions, and discussions.
 */
public interface ConversationService {

	/**
	 * Get conversation thread (comments, replies, reactions) for a specific transaction.
	 */
	ConversationDTO getTransactionConversation(Long transactionId, Long currentUserId);

	/**
	 * Post a comment (or 1-level reply) on a transaction.
	 */
	CommentDTO addTransactionComment(Long transactionId, Long currentUserId, PostCommentRequest request);

	/**
	 * Toggle/change a reaction on a transaction.
	 */
	ReactionSummaryDTO toggleTransactionReaction(Long transactionId, Long currentUserId, String reactionType);

	/**
	 * Get detailed reactions for a transaction.
	 */
	List<ReactionSummaryDTO> getTransactionReactions(Long transactionId, Long currentUserId);

	/**
	 * List general discussion messages and replies in a Pocket Group.
	 */
	ConversationDTO getPocketDiscussion(Long pocketId, Long currentUserId, int page, int size);

	/**
	 * Post a general discussion topic/message in a Pocket Group.
	 */
	CommentDTO postPocketDiscussion(Long pocketId, Long currentUserId, PostCommentRequest request);

	/**
	 * Reply directly to any existing comment or discussion message.
	 */
	CommentDTO addReply(Long parentCommentId, Long currentUserId, PostCommentRequest request);

	/**
	 * Soft-delete a comment or reply (preserves thread hierarchy).
	 */
	void deleteComment(Long commentId, Long currentUserId);

	/**
	 * Toggle/change a reaction on a comment or reply.
	 */
	ReactionSummaryDTO toggleCommentReaction(Long commentId, Long currentUserId, String reactionType);

	/**
	 * List eligible Pocket Group members for @mention autocompletion.
	 */
	List<PocketMemberCandidateDTO> listPocketMembers(Long pocketId, Long currentUserId);
}
