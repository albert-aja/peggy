package com.peggy.business.contact;

import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.RecentInteraction;
import com.peggy.business.contact.mapper.RecentInteractionMapper;
import com.peggy.business.contact.service.impl.RecentInteractionServiceImpl;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RecentInteractionServiceTest {

	@Mock
	private RecentInteractionMapper recentInteractionMapper;

	@InjectMocks
	private RecentInteractionServiceImpl recentInteractionService;

	@org.junit.jupiter.api.BeforeEach
	void setUp() {
		org.springframework.test.util.ReflectionTestUtils.setField(recentInteractionService, "baseMapper", recentInteractionMapper);
	}

	@Test
	@DisplayName("Unidirectional interaction records atomic upsert for (actor, counterpart) only")
	void testRecordUnidirectionalInteraction() {
		Long actorId = 100L;
		Long counterpartId = 200L;

		when(recentInteractionMapper.upsertInteraction(eq(actorId), eq(counterpartId), eq(2.0), any(LocalDateTime.class)))
				.thenReturn(1);

		recentInteractionService.recordInteraction(actorId, counterpartId, InteractionEventType.POCKET_INVITATION_SENT);

		verify(recentInteractionMapper).upsertInteraction(eq(actorId), eq(counterpartId), eq(2.0), any(LocalDateTime.class));
		verify(recentInteractionMapper, never()).upsertInteraction(eq(counterpartId), eq(actorId), anyDouble(), any(LocalDateTime.class));
	}

	@Test
	@DisplayName("Bidirectional interaction records atomic upsert for both (A, B) and (B, A)")
	void testRecordBidirectionalInteraction() {
		Long actorId = 100L;
		Long counterpartId = 200L;

		when(recentInteractionMapper.upsertInteraction(anyLong(), anyLong(), eq(5.0), any(LocalDateTime.class)))
				.thenReturn(1);

		recentInteractionService.recordInteraction(actorId, counterpartId, InteractionEventType.CONTACT_REQUEST_ACCEPTED);

		verify(recentInteractionMapper).upsertInteraction(eq(actorId), eq(counterpartId), eq(5.0), any(LocalDateTime.class));
		verify(recentInteractionMapper).upsertInteraction(eq(counterpartId), eq(actorId), eq(5.0), any(LocalDateTime.class));
	}

	@Test
	@DisplayName("Self-interaction is safely ignored without database query")
	void testSelfInteractionIgnored() {
		recentInteractionService.recordInteraction(100L, 100L, InteractionEventType.CONTACT_REQUEST_SENT);
		verifyNoInteractions(recentInteractionMapper);
	}

	@Test
	@DisplayName("Ranking formula applies recency time decay where recent activity scores higher")
	void testRecencyTimeDecay() {
		BigDecimal rawScore = BigDecimal.valueOf(10.0);
		LocalDateTime today = LocalDateTime.now();
		LocalDateTime twentyDaysAgo = LocalDateTime.now().minusDays(20);

		double scoreRecent = recentInteractionService.calculateScore(rawScore, today, false);
		double scoreOlder = recentInteractionService.calculateScore(rawScore, twentyDaysAgo, false);

		// Score recent should be ~10.0, score older should be 10 / (1 + 0.05 * 20) = 10 / 2 = 5.0
		assertTrue(scoreRecent > scoreOlder, "Recent score must be strictly greater than older score");
		assertEquals(10.0, scoreRecent, 0.1);
		assertEquals(5.0, scoreOlder, 0.1);
	}

	@Test
	@DisplayName("Contact bonus (+5.0) is correctly awarded to accepted contacts")
	void testContactBonusAwarded() {
		BigDecimal rawScore = BigDecimal.valueOf(4.0);
		LocalDateTime today = LocalDateTime.now();

		double nonContactScore = recentInteractionService.calculateScore(rawScore, today, false);
		double contactScore = recentInteractionService.calculateScore(rawScore, today, true);

		assertEquals(nonContactScore + 5.0, contactScore, 0.001);
	}
}
