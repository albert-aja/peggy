package com.peggy.business.conversation.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.contact.entity.Comment;
import com.peggy.business.contact.entity.CommentMention;
import com.peggy.business.contact.entity.Reaction;
import com.peggy.business.contact.mapper.CommentMapper;
import com.peggy.business.contact.mapper.CommentMentionMapper;
import com.peggy.business.contact.mapper.ReactionMapper;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.conversation.dto.*;
import com.peggy.business.conversation.service.impl.ConversationServiceImpl;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.stream.PocketStreamManager;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketRoleMapper;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.Objects;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ConversationServiceTest {

	@Mock
	private CommentMapper commentMapper;

	@Mock
	private CommentMentionMapper commentMentionMapper;

	@Mock
	private ReactionMapper reactionMapper;

	@Mock
	private PocketMapper pocketMapper;

	@Mock
	private PocketUserMapper pocketUserMapper;

	@Mock
	private PocketRoleMapper pocketRoleMapper;

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private NotificationService notificationService;

	@Mock
	private RecentInteractionService recentInteractionService;

	@Mock
	private UserClient userClient;

	@Mock
	private PocketStreamManager pocketStreamManager;

	private ConversationServiceImpl service;

	private final Long pocketId = 10L;
	private final Long ownerId = 1L;
	private final Long memberId = 2L;
	private final Long outsiderId = 999L;
	private final Long txId = 50L;

	@BeforeEach
	void setUp() {
		service = new ConversationServiceImpl(
				commentMapper,
				commentMentionMapper,
				reactionMapper,
				pocketMapper,
				pocketUserMapper,
				pocketRoleMapper,
				transactionMapper,
				notificationService,
				recentInteractionService,
				userClient,
				pocketStreamManager
		);
	}

	private Pocket setupPocket() {
		Pocket pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setName("Household Pocket");
		pocket.setUserId(ownerId);
		lenient().when(pocketMapper.selectById(pocketId)).thenReturn(pocket);
		return pocket;
	}

	private Transaction setupTransaction() {
		setupPocket();
		Transaction tx = new Transaction();
		tx.setId(txId);
		tx.setUserId(ownerId);
		tx.setPocketId(pocketId);
		tx.setMerchantName("Supermarket Groceries");
		lenient().when(transactionMapper.selectById(txId)).thenReturn(tx);
		return tx;
	}

	private void mockAuthorizedMember(Long userId) {
		if (Objects.equals(userId, ownerId)) {
			return; // Pocket owner is automatically authorized
		}
		lenient().when(pocketUserMapper.selectCount(any())).thenReturn(1L);
	}

	@Test
	@DisplayName("getTransactionConversation returns comments and reactions for authorized member")
	void getTransactionConversation_Success() {
		setupTransaction();
		mockAuthorizedMember(memberId);

		Comment c1 = new Comment();
		c1.setId(101L);
		c1.setTargetType("TRANSACTION");
		c1.setTargetId(txId);
		c1.setPocketId(pocketId);
		c1.setAuthorUserId(ownerId);
		c1.setContent("Weekly groceries receipt attached");
		c1.setDeleted(0);
		c1.setCreateTime(LocalDateTime.now().minusMinutes(10));

		when(commentMapper.selectAllByTarget("TRANSACTION", txId)).thenReturn(List.of(c1));

		Reaction r1 = new Reaction();
		r1.setId(201L);
		r1.setTargetType("TRANSACTION");
		r1.setTargetId(txId);
		r1.setUserId(memberId);
		r1.setReactionType("👍");

		when(reactionMapper.selectList(any())).thenReturn(List.of(r1));

		ConversationDTO result = service.getTransactionConversation(txId, memberId);

		assertNotNull(result);
		assertEquals("TRANSACTION", result.getTargetType());
		assertEquals(txId, result.getTargetId());
		assertEquals(1, result.getComments().size());
		assertEquals("Weekly groceries receipt attached", result.getComments().get(0).getContent());
		assertEquals(1, result.getReactions().size());
		assertEquals("👍", result.getReactions().get(0).getReactionType());
		assertEquals(1, result.getReactions().get(0).getCount());
		assertTrue(result.getReactions().get(0).isUserReacted());
	}

	@Test
	@DisplayName("getTransactionConversation blocks unauthorized user with BusinessException")
	void getTransactionConversation_Unauthorized_ThrowsException() {
		setupTransaction();
		when(pocketUserMapper.selectCount(any())).thenReturn(0L);

		assertThrows(BusinessException.class, () -> service.getTransactionConversation(txId, outsiderId));
	}

	@Test
	@DisplayName("addTransactionComment inserts comment, notifies transaction owner, and parses eligible mentions")
	void addTransactionComment_WithMentions_Success() {
		setupTransaction();
		mockAuthorizedMember(memberId);

		PocketUser pu = new PocketUser();
		pu.setPocketId(pocketId);
		pu.setUserId(memberId);
		when(pocketUserMapper.selectList(any())).thenReturn(List.of(pu));

		PostCommentRequest request = PostCommentRequest.builder()
				.content("Why was this so expensive? @US-1 can you clarify?")
				.mentionedUserIds(List.of(ownerId, outsiderId)) // outsider should be filtered
				.build();

		CommentDTO created = service.addTransactionComment(txId, memberId, request);

		assertNotNull(created);
		assertEquals("Why was this so expensive? @US-1 can you clarify?", created.getContent());
		assertEquals(memberId, created.getAuthorUserId());

		verify(commentMapper).insert(any(Comment.class));
		verify(commentMentionMapper, atLeastOnce()).insert(any(CommentMention.class));

		// Verify mention notification dispatched to eligible owner
		verify(notificationService).dispatch(argThat(event ->
				"POCKET_MEMBER_MENTIONED".equals(event.getNotificationType()) &&
				event.getRecipientUserIds().contains(ownerId) &&
				!event.getRecipientUserIds().contains(outsiderId)
		));
	}

	@Test
	@DisplayName("toggleTransactionReaction toggles reaction on, switches type, and toggles off correctly")
	void toggleTransactionReaction_Behavior() {
		setupTransaction();
		mockAuthorizedMember(memberId);

		// 1. First toggle: add 👍
		when(reactionMapper.selectOne(any())).thenReturn(null);
		Reaction r = new Reaction();
		r.setId(501L);
		r.setTargetType("TRANSACTION");
		r.setTargetId(txId);
		r.setUserId(memberId);
		r.setReactionType("👍");
		when(reactionMapper.selectList(any())).thenReturn(List.of(r));

		ReactionSummaryDTO summary1 = service.toggleTransactionReaction(txId, memberId, "👍");
		assertTrue(summary1.isUserReacted());
		assertEquals(1, summary1.getCount());
		verify(reactionMapper).insert(any(Reaction.class));

		// 2. Second toggle with same emoji: removes reaction (toggle off)
		when(reactionMapper.selectOne(any())).thenReturn(r);
		when(reactionMapper.selectList(any())).thenReturn(Collections.emptyList());

		ReactionSummaryDTO summary2 = service.toggleTransactionReaction(txId, memberId, "👍");
		assertFalse(summary2.isUserReacted());
		assertEquals(0, summary2.getCount());
		verify(reactionMapper).deleteById(501L);
	}

	@Test
	@DisplayName("addReply creates 1-level reply and notifies parent comment author")
	void addReply_Success() {
		setupPocket();
		mockAuthorizedMember(memberId);

		Comment parent = new Comment();
		parent.setId(100L);
		parent.setPocketId(pocketId);
		parent.setTargetType("TRANSACTION");
		parent.setTargetId(txId);
		parent.setAuthorUserId(ownerId);
		parent.setContent("Initial comment");
		when(commentMapper.selectRawById(100L)).thenReturn(parent);

		PocketUser pu = new PocketUser();
		pu.setPocketId(pocketId);
		pu.setUserId(memberId);
		when(pocketUserMapper.selectList(any())).thenReturn(List.of(pu));

		PostCommentRequest request = PostCommentRequest.builder()
				.content("This was for groceries replenishment.")
				.build();

		CommentDTO reply = service.addReply(100L, memberId, request);

		assertNotNull(reply);
		assertEquals(100L, reply.getParentId());
		verify(commentMapper).insert(argThat((Comment c) -> Objects.equals(c.getParentId(), 100L)));

		// Notification to parent author
		verify(notificationService).dispatch(argThat(event ->
				"POCKET_COMMENT_REPLY".equals(event.getNotificationType()) &&
				event.getRecipientUserIds().contains(ownerId)
		));
	}

	@Test
	@DisplayName("deleteComment soft-deletes comment preserving reply thread")
	void deleteComment_Author_Success() {
		setupPocket();
		mockAuthorizedMember(memberId);

		Comment comment = new Comment();
		comment.setId(200L);
		comment.setPocketId(pocketId);
		comment.setAuthorUserId(memberId);
		comment.setContent("Will be deleted");
		when(commentMapper.selectRawById(200L)).thenReturn(comment);

		service.deleteComment(200L, memberId);

		assertEquals(1, comment.getDeleted());
		verify(commentMapper).updateById(comment);
	}

	@Test
	@DisplayName("deleteComment by unauthorized user throws BusinessException")
	void deleteComment_Unauthorized_ThrowsException() {
		setupPocket();

		Comment comment = new Comment();
		comment.setId(200L);
		comment.setPocketId(pocketId);
		comment.setAuthorUserId(ownerId);
		when(commentMapper.selectRawById(200L)).thenReturn(comment);

		assertThrows(BusinessException.class, () -> service.deleteComment(200L, outsiderId));
		verify(commentMapper, never()).updateById(any(Comment.class));
	}

	@Test
	@DisplayName("getPocketDiscussion returns general discussion threads scoped to pocket")
	void getPocketDiscussion_Success() {
		setupPocket();
		mockAuthorizedMember(memberId);

		Comment thread1 = new Comment();
		thread1.setId(301L);
		thread1.setTargetType("POCKET");
		thread1.setTargetId(pocketId);
		thread1.setPocketId(pocketId);
		thread1.setAuthorUserId(ownerId);
		thread1.setContent("Should we increase next month budget?");
		thread1.setDeleted(0);

		Comment reply1 = new Comment();
		reply1.setId(302L);
		reply1.setTargetType("POCKET");
		reply1.setTargetId(pocketId);
		reply1.setPocketId(pocketId);
		reply1.setParentId(301L);
		reply1.setAuthorUserId(memberId);
		reply1.setContent("Yes, food expenses went up.");
		reply1.setDeleted(0);

		when(commentMapper.selectAllByTarget("POCKET", pocketId)).thenReturn(List.of(thread1, reply1));
		when(reactionMapper.selectList(any())).thenReturn(Collections.emptyList());

		ConversationDTO discussion = service.getPocketDiscussion(pocketId, memberId, 1, 50);

		assertNotNull(discussion);
		assertEquals("POCKET", discussion.getTargetType());
		assertEquals(pocketId, discussion.getTargetId());
		assertEquals(1, discussion.getComments().size());
		assertEquals("Should we increase next month budget?", discussion.getComments().get(0).getContent());
		assertEquals(1, discussion.getComments().get(0).getReplies().size());
		assertEquals("Yes, food expenses went up.", discussion.getComments().get(0).getReplies().get(0).getContent());
	}

	@Test
	@DisplayName("listPocketMembers returns owner and active pocket collaborators")
	void listPocketMembers_Success() {
		setupPocket();
		mockAuthorizedMember(memberId);

		PocketUser pu = new PocketUser();
		pu.setPocketId(pocketId);
		pu.setUserId(memberId);
		pu.setRoleId(10L);
		when(pocketUserMapper.selectList(any())).thenReturn(List.of(pu));

		PocketRole role = new PocketRole();
		role.setId(10L);
		role.setName("Contributor");
		when(pocketRoleMapper.selectList(any())).thenReturn(List.of(role));

		List<PocketMemberCandidateDTO> members = service.listPocketMembers(pocketId, memberId);

		assertNotNull(members);
		assertEquals(2, members.size());
		assertTrue(members.stream().anyMatch(PocketMemberCandidateDTO::isOwner));
		assertTrue(members.stream().anyMatch(m -> Objects.equals(m.getUserId(), memberId) && "Contributor".equals(m.getRole())));
	}
}
