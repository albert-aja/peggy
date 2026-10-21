package com.peggy.business.contact;

import com.peggy.business.client.base.UserClient;
import com.peggy.business.contact.dto.ContactDTO;
import com.peggy.business.contact.dto.InviteCandidateDTO;
import com.peggy.business.contact.entity.RecentInteraction;
import com.peggy.business.contact.service.ContactService;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.contact.service.impl.InvitePickerServiceImpl;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.business.pocketcollab.service.PocketUserService;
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
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class InvitePickerServiceTest {

	@Mock
	private ContactService contactService;

	@Mock
	private RecentInteractionService recentInteractionService;

	@Mock
	private PocketUserService pocketUserService;

	@Mock
	private PocketInvitationService pocketInvitationService;

	@Mock
	private UserClient userClient;

	@InjectMocks
	private InvitePickerServiceImpl invitePickerService;

	@Test
	@DisplayName("Invite picker combines contacts and recent interactions, deduplicating overlaps and excluding caller")
	void testCombineContactsAndInteractionsDeduplicated() {
		Long callerId = 100L;

		// User 200 is an accepted contact
		ContactDTO contact200 = ContactDTO.builder().contactUserId(200L).displayName("Alice").build();
		when(contactService.listContacts(callerId, "accepted", null)).thenReturn(List.of(contact200));

		// User 200 AND User 300 have recent interactions
		RecentInteraction ri200 = new RecentInteraction();
		ri200.setUserId(callerId);
		ri200.setOtherUserId(200L);
		ri200.setScore(BigDecimal.valueOf(10.0));
		ri200.setLastInteractedAt(LocalDateTime.now());

		RecentInteraction ri300 = new RecentInteraction();
		ri300.setUserId(callerId);
		ri300.setOtherUserId(300L);
		ri300.setScore(BigDecimal.valueOf(5.0));
		ri300.setLastInteractedAt(LocalDateTime.now().minusDays(1));

		when(recentInteractionService.getRecentInteractions(callerId, 100)).thenReturn(List.of(ri200, ri300));
		when(contactService.isBlocked(anyLong(), anyLong())).thenReturn(false);

		when(recentInteractionService.calculateScore(any(), any(), eq(true))).thenReturn(15.0);
		when(recentInteractionService.calculateScore(any(), any(), eq(false))).thenReturn(5.0);

		List<InviteCandidateDTO> candidates = invitePickerService.getCandidates(callerId, null, null, 1, 20);

		// Must contain exactly 2 unique candidates (200 and 300), no caller (100)
		assertEquals(2, candidates.size());
		assertEquals(200L, candidates.get(0).getUserId());
		assertTrue(candidates.get(0).getIsContact());
		assertEquals(15.0, candidates.get(0).getScore());

		assertEquals(300L, candidates.get(1).getUserId());
		assertFalse(candidates.get(1).getIsContact());
		assertEquals(5.0, candidates.get(1).getScore());
	}

	@Test
	@DisplayName("Invite picker excludes users who are blocked")
	void testBlockedUsersExcluded() {
		Long callerId = 100L;

		ContactDTO contact200 = ContactDTO.builder().contactUserId(200L).displayName("BlockedUser").build();
		when(contactService.listContacts(callerId, "accepted", null)).thenReturn(List.of(contact200));
		when(recentInteractionService.getRecentInteractions(callerId, 100)).thenReturn(List.of());

		when(contactService.isBlocked(callerId, 200L)).thenReturn(true);

		List<InviteCandidateDTO> candidates = invitePickerService.getCandidates(callerId, null, null, 1, 20);

		assertTrue(candidates.isEmpty(), "Blocked user must be excluded from invite candidates");
	}

	@Test
	@DisplayName("Invite picker scoped to a pocket excludes existing pocket members and pending invitees")
	void testPocketMembersAndPendingInviteesExcluded() {
		Long callerId = 100L;
		Long pocketId = 10L;

		// Candidates: 200, 300, 400
		ContactDTO c200 = ContactDTO.builder().contactUserId(200L).displayName("MemberUser").build();
		ContactDTO c300 = ContactDTO.builder().contactUserId(300L).displayName("PendingUser").build();
		ContactDTO c400 = ContactDTO.builder().contactUserId(400L).displayName("AvailableUser").build();
		when(contactService.listContacts(callerId, "accepted", null)).thenReturn(List.of(c200, c300, c400));
		when(recentInteractionService.getRecentInteractions(callerId, 100)).thenReturn(List.of());
		when(contactService.isBlocked(anyLong(), anyLong())).thenReturn(false);

		// User 200 is already a member
		PocketUser pu = new PocketUser();
		pu.setUserId(200L);
		pu.setPocketId(pocketId);
		when(pocketUserService.listByPocketId(pocketId)).thenReturn(List.of(pu));

		// User 300 has a pending invitation
		PocketInvitation pi = new PocketInvitation();
		pi.setInvitedUserId(300L);
		pi.setPocketId(pocketId);
		pi.setStatus("pending");
		when(pocketInvitationService.listByPocketId(pocketId)).thenReturn(List.of(pi));

		List<InviteCandidateDTO> candidates = invitePickerService.getCandidates(callerId, null, pocketId, 1, 20);

		// Only User 400 remains
		assertEquals(1, candidates.size());
		assertEquals(400L, candidates.get(0).getUserId());
	}
}
