package com.peggy.business.conversation.controller;

import com.peggy.business.conversation.dto.*;
import com.peggy.business.conversation.service.ConversationService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ConversationControllerTest {

	@Mock
	private ConversationService conversationService;

	private ConversationController controller;

	private final Long userId = 1L;
	private final Long txId = 55L;
	private final Long pocketId = 10L;

	@BeforeEach
	void setUp() {
		controller = new ConversationController(conversationService);
	}

	@Test
	@DisplayName("getTransactionConversation delegates to service")
	void testGetTransactionConversation() {
		ConversationDTO dto = ConversationDTO.builder()
				.targetType("TRANSACTION")
				.targetId(txId)
				.pocketId(pocketId)
				.comments(new ArrayList<>())
				.reactions(new ArrayList<>())
				.build();

		when(conversationService.getTransactionConversation(txId, userId)).thenReturn(dto);

		BaseResponse<ConversationDTO> resp = controller.getTransactionConversation(userId, txId);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals("TRANSACTION", resp.getData().getTargetType());
		verify(conversationService).getTransactionConversation(txId, userId);
	}

	@Test
	@DisplayName("addTransactionComment delegates to service")
	void testAddTransactionComment() {
		PostCommentRequest req = PostCommentRequest.builder().content("What was this expense?").build();
		CommentDTO created = CommentDTO.builder()
				.id(101L)
				.targetType("TRANSACTION")
				.targetId(txId)
				.content("What was this expense?")
				.createdAt(LocalDateTime.now())
				.build();

		when(conversationService.addTransactionComment(txId, userId, req)).thenReturn(created);

		BaseResponse<CommentDTO> resp = controller.addTransactionComment(userId, txId, req);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals("What was this expense?", resp.getData().getContent());
		verify(conversationService).addTransactionComment(txId, userId, req);
	}

	@Test
	@DisplayName("toggleTransactionReaction delegates to service")
	void testToggleTransactionReaction() {
		ToggleReactionRequest req = ToggleReactionRequest.builder().reactionType("❤️").build();
		ReactionSummaryDTO summary = ReactionSummaryDTO.builder().reactionType("❤️").count(1).userReacted(true).build();

		when(conversationService.toggleTransactionReaction(txId, userId, "❤️")).thenReturn(summary);

		BaseResponse<ReactionSummaryDTO> resp = controller.toggleTransactionReaction(userId, txId, req);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals("❤️", resp.getData().getReactionType());
		assertTrue(resp.getData().isUserReacted());
	}

	@Test
	@DisplayName("getPocketDiscussion delegates to service")
	void testGetPocketDiscussion() {
		ConversationDTO dto = ConversationDTO.builder()
				.targetType("POCKET")
				.targetId(pocketId)
				.pocketId(pocketId)
				.comments(new ArrayList<>())
				.reactions(new ArrayList<>())
				.build();

		when(conversationService.getPocketDiscussion(pocketId, userId, 1, 50)).thenReturn(dto);

		BaseResponse<ConversationDTO> resp = controller.getPocketDiscussion(userId, pocketId, 1, 50);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals("POCKET", resp.getData().getTargetType());
		verify(conversationService).getPocketDiscussion(pocketId, userId, 1, 50);
	}

	@Test
	@DisplayName("listPocketMembers delegates to service")
	void testListPocketMembers() {
		PocketMemberCandidateDTO m1 = PocketMemberCandidateDTO.builder().userId(1L).name("Alice").isOwner(true).build();
		when(conversationService.listPocketMembers(pocketId, userId)).thenReturn(List.of(m1));

		BaseResponse<List<PocketMemberCandidateDTO>> resp = controller.listPocketMembers(userId, pocketId);

		assertNotNull(resp);
		assertEquals(1, resp.getData().size());
		assertEquals("Alice", resp.getData().get(0).getName());
	}

	@Test
	@DisplayName("addReply delegates to service")
	void testAddReply() {
		PostCommentRequest req = PostCommentRequest.builder().content("Replying to comment").build();
		CommentDTO reply = CommentDTO.builder().id(102L).parentId(101L).content("Replying to comment").build();

		when(conversationService.addReply(101L, userId, req)).thenReturn(reply);

		BaseResponse<CommentDTO> resp = controller.addReply(userId, 101L, req);

		assertNotNull(resp);
		assertEquals(101L, resp.getData().getParentId());
		verify(conversationService).addReply(101L, userId, req);
	}

	@Test
	@DisplayName("deleteComment delegates to service")
	void testDeleteComment() {
		doNothing().when(conversationService).deleteComment(101L, userId);

		BaseResponse<Void> resp = controller.deleteComment(userId, 101L);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		verify(conversationService).deleteComment(101L, userId);
	}
}
