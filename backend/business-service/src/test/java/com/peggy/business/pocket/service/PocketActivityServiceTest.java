package com.peggy.business.pocket.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.Activity;
import com.peggy.business.contact.entity.Comment;
import com.peggy.business.contact.entity.Reaction;
import com.peggy.business.contact.mapper.ActivityMapper;
import com.peggy.business.contact.mapper.CommentMapper;
import com.peggy.business.contact.mapper.ReactionMapper;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.pocket.dto.ActivityCommentDTO;
import com.peggy.business.pocket.dto.ActivityReactionDTO;
import com.peggy.business.pocket.dto.PocketActivityDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.service.impl.PocketActivityServiceImpl;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PocketActivityServiceTest {

	@Mock
	private ActivityMapper activityMapper;

	@Mock
	private CommentMapper commentMapper;

	@Mock
	private ReactionMapper reactionMapper;

	@Mock
	private PocketMapper pocketMapper;

	@Mock
	private PocketUserMapper pocketUserMapper;

	@Mock
	private NotificationService notificationService;

	@Mock
	private RecentInteractionService recentInteractionService;

	@Mock
	private com.peggy.business.pocket.stream.PocketStreamManager pocketStreamManager;

	@Mock
	private UserClient userClient;

	private final ObjectMapper objectMapper = new ObjectMapper();

	private PocketActivityServiceImpl service;

	@BeforeEach
	void setUp() {
		service = new PocketActivityServiceImpl(
				activityMapper,
				commentMapper,
				reactionMapper,
				pocketMapper,
				pocketUserMapper,
				notificationService,
				recentInteractionService,
				objectMapper,
				pocketStreamManager,
				userClient
		);
	}

	@Test
	@DisplayName("postMessage creates activity, notifies other members, and records interactions")
	void postMessage_Success() {
		Long pocketId = 100L;
		Long senderId = 1L;
		Long memberId = 2L;

		Pocket pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setName("Vacation Pocket");
		pocket.setUserId(senderId);

		when(pocketMapper.selectById(pocketId)).thenReturn(pocket);

		PocketUser pu = new PocketUser();
		pu.setPocketId(pocketId);
		pu.setUserId(memberId);
		when(pocketUserMapper.selectList(any())).thenReturn(List.of(pu));

		PocketActivityDTO result = service.postMessage(pocketId, senderId, "Hey team, added dinner receipts!");

		assertNotNull(result);
		assertEquals("CHAT_MESSAGE", result.getEventType());
		assertEquals("Hey team, added dinner receipts!", result.getContent());
		assertEquals(senderId, result.getActorUserId());

		verify(activityMapper).insert(any(Activity.class));
		verify(notificationService).dispatch(argThat(event ->
				"CHAT".equals(event.getCategory()) &&
				event.getRecipientUserIds().contains(memberId) &&
				!event.getRecipientUserIds().contains(senderId)
		));
		verify(recentInteractionService).recordInteraction(senderId, memberId, InteractionEventType.SHARED_POCKET_ACTIVITY);
	}

	@Test
	@DisplayName("addComment saves comment and notifies activity author")
	void addComment_Success() {
		Long activityId = 50L;
		Long authorId = 1L;
		Long commenterId = 2L;

		Activity activity = new Activity();
		activity.setId(activityId);
		activity.setPocketId(100L);
		activity.setActorUserId(authorId);

		when(activityMapper.selectById(activityId)).thenReturn(activity);

		ActivityCommentDTO comment = service.addComment(activityId, commenterId, "Awesome, thanks!");

		assertNotNull(comment);
		assertEquals("Awesome, thanks!", comment.getContent());
		assertEquals(commenterId, comment.getAuthorUserId());

		verify(commentMapper).insert(any(Comment.class));
		verify(notificationService).dispatch(argThat(event ->
				event.getRecipientUserIds().contains(authorId)
		));
	}

	@Test
	@DisplayName("toggleReaction adds reaction then toggles off on second tap")
	void toggleReaction_ToggleBehavior() {
		Long activityId = 50L;
		Long userId = 1L;

		Activity activity = new Activity();
		activity.setId(activityId);
		when(activityMapper.selectById(activityId)).thenReturn(activity);

		// First tap: no existing reaction
		when(reactionMapper.selectOne(any())).thenReturn(null);
		when(reactionMapper.selectCount(any())).thenReturn(1L);

		ActivityReactionDTO r1 = service.toggleReaction(activityId, userId, "LIKE");
		assertTrue(r1.isUserReacted());
		assertEquals(1, r1.getCount());
		verify(reactionMapper).insert(any(Reaction.class));

		// Second tap: existing reaction with same type -> delete
		Reaction existing = new Reaction();
		existing.setId(99L);
		existing.setActivityId(activityId);
		existing.setUserId(userId);
		existing.setReactionType("LIKE");

		when(reactionMapper.selectOne(any())).thenReturn(existing);
		when(reactionMapper.selectCount(any())).thenReturn(0L);

		ActivityReactionDTO r2 = service.toggleReaction(activityId, userId, "LIKE");
		assertFalse(r2.isUserReacted());
		assertEquals(0, r2.getCount());
		verify(reactionMapper).deleteById(99L);
	}

	@Test
	@DisplayName("listActivities returns enriched DTOs with comments and reactions")
	void listActivities_Success() {
		Long pocketId = 100L;
		Long userId = 1L;

		Activity a1 = new Activity();
		a1.setId(10L);
		a1.setPocketId(pocketId);
		a1.setActorUserId(userId);
		a1.setEventType("CHAT_MESSAGE");
		a1.setMetadata("{\"message\":\"Hello world\"}");
		a1.setCreatedAt(LocalDateTime.now());

		Page<Activity> page = new Page<>();
		page.setRecords(List.of(a1));
		when(activityMapper.selectPage(any(), any())).thenReturn(page);

		Comment c1 = new Comment();
		c1.setId(20L);
		c1.setActivityId(10L);
		c1.setAuthorUserId(2L);
		c1.setContent("Replying to hello");
		c1.setCreatedAt(LocalDateTime.now());
		when(commentMapper.selectList(any())).thenReturn(List.of(c1));

		Reaction r1 = new Reaction();
		r1.setId(30L);
		r1.setActivityId(10L);
		r1.setUserId(userId);
		r1.setReactionType("HEART");
		when(reactionMapper.selectList(any())).thenReturn(List.of(r1));

		List<PocketActivityDTO> list = service.listActivities(pocketId, userId, 1, 20);

		assertEquals(1, list.size());
		PocketActivityDTO dto = list.get(0);
		assertEquals("Hello world", dto.getContent());
		assertEquals(1, dto.getComments().size());
		assertEquals("Replying to hello", dto.getComments().get(0).getContent());
		assertEquals(1, dto.getReactions().size());
		assertEquals("HEART", dto.getReactions().get(0).getReactionType());
		assertTrue(dto.getReactions().get(0).isUserReacted());
	}
}
