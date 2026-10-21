package com.peggy.business.pocket.stream;

import com.peggy.business.pocket.dto.ActivityCommentDTO;
import com.peggy.business.pocket.dto.ActivityReactionDTO;
import com.peggy.business.pocket.dto.PocketActivityDTO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

class PocketStreamManagerTest {

	private PocketStreamManager streamManager;

	@BeforeEach
	void setUp() {
		streamManager = new PocketStreamManager();
	}

	@Test
	@DisplayName("subscribe registers client and sends initial connected event")
	void testSubscribe() {
		SseEmitter emitter = streamManager.subscribe(101L, 1L);
		assertNotNull(emitter);
		assertEquals(1, streamManager.getActiveSubscriptionCount(101L));
	}

	@Test
	@DisplayName("broadcastActivity delivers event without throwing errors")
	void testBroadcastActivity() {
		SseEmitter emitter = streamManager.subscribe(202L, 2L);
		assertNotNull(emitter);

		PocketActivityDTO dto = PocketActivityDTO.builder()
				.id(50L)
				.pocketId(202L)
				.actorUserId(2L)
				.actorName("Bob")
				.actorUserCode("US-BOB")
				.eventType("CHAT_MESSAGE")
				.content("Testing real-time live sync")
				.createdAt(LocalDateTime.now())
				.build();

		assertDoesNotThrow(() -> streamManager.broadcastActivity(202L, dto));
	}

	@Test
	@DisplayName("broadcastComment delivers comment update")
	void testBroadcastComment() {
		SseEmitter emitter = streamManager.subscribe(303L, 3L);
		assertNotNull(emitter);

		ActivityCommentDTO comment = ActivityCommentDTO.builder()
				.id(1L)
				.activityId(50L)
				.authorUserId(3L)
				.authorName("Charlie")
				.content("Looks great!")
				.createdAt(LocalDateTime.now())
				.build();

		assertDoesNotThrow(() -> streamManager.broadcastComment(303L, 50L, comment));
	}

	@Test
	@DisplayName("broadcastReaction delivers reaction change")
	void testBroadcastReaction() {
		SseEmitter emitter = streamManager.subscribe(404L, 4L);
		assertNotNull(emitter);

		ActivityReactionDTO reaction = ActivityReactionDTO.builder()
				.reactionType("👍")
				.count(3)
				.userReacted(true)
				.build();

		assertDoesNotThrow(() -> streamManager.broadcastReaction(404L, 50L, reaction));
	}

	@Test
	@DisplayName("sendHeartbeat pings active emitters safely")
	void testSendHeartbeat() {
		streamManager.subscribe(505L, 5L);
		assertDoesNotThrow(() -> streamManager.sendHeartbeat());
	}
}
