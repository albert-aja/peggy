package com.peggy.business.pocketcollab.service;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketInvitationMapper;
import com.peggy.business.pocketcollab.service.impl.PocketInvitationServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PocketInvitationServiceTest {

	@Mock
	private PocketInvitationMapper invitationMapper;

	@Mock
	private PocketUserService pocketUserService;

	@Mock
	private PocketRoleService pocketRoleService;

	@Mock
	private PocketService pocketService;

	@Mock
	private PocketInvitationNotificationHelper notificationHelper;

	private PocketInvitationServiceImpl invitationService;

	@BeforeEach
	void setUp() {
		invitationService = new PocketInvitationServiceImpl(
				pocketUserService,
				pocketRoleService,
				pocketService,
				notificationHelper
		);
		ReflectionTestUtils.setField(invitationService, "baseMapper", invitationMapper);
	}

	@Test
	@DisplayName("Accept invitation successfully creates membership and marks invitation accepted")
	void testAcceptInvitationSuccess() {
		Long userId = 100L;
		Long invitationId = 1L;
		Long pocketId = 50L;
		Long roleId = 10L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setPocketId(pocketId);
		invitation.setInvitedUserId(userId);
		invitation.setInvitedBy(200L);
		invitation.setRoleId(roleId);
		invitation.setStatus("pending");
		invitation.setExpiresAt(LocalDateTime.now().plusDays(5));

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);
		when(pocketUserService.listByPocketId(pocketId)).thenReturn(Collections.emptyList());
		when(invitationMapper.updateById(any(PocketInvitation.class))).thenReturn(1);

		Pocket pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setName("Vacation Fund");
		when(pocketService.getById(pocketId)).thenReturn(pocket);

		PocketInvitation result = invitationService.acceptInvitation(userId, invitationId);

		assertNotNull(result);
		assertEquals("accepted", result.getStatus());
		assertNotNull(result.getRespondedAt());

		// Verify pocket membership created with correct role
		ArgumentCaptor<PocketUser> userCaptor = ArgumentCaptor.forClass(PocketUser.class);
		verify(pocketUserService).save(userCaptor.capture());
		PocketUser savedUser = userCaptor.getValue();
		assertEquals(userId, savedUser.getUserId());
		assertEquals(pocketId, savedUser.getPocketId());
		assertEquals(roleId, savedUser.getRoleId());

		// Verify post-commit notification triggered for inviter
		verify(notificationHelper).notifyInvitationAccepted(eq(200L), eq(userId), eq("Vacation Fund"), eq(pocketId));
	}

	@Test
	@DisplayName("Accept invitation fails if invitation not found")
	void testAcceptInvitationNotFound() {
		Long userId = 100L;
		Long invitationId = 999L;

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(null);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.acceptInvitation(userId, invitationId));
		assertEquals("INVITATION_NOT_FOUND", ex.getCode());
		verify(pocketUserService, never()).save(any());
	}

	@Test
	@DisplayName("Accept invitation fails if user is not the intended invitee")
	void testAcceptInvitationWrongUser() {
		Long userId = 100L;
		Long invitationId = 1L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setInvitedUserId(200L); // Addressed to different user
		invitation.setStatus("pending");

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.acceptInvitation(userId, invitationId));
		assertEquals("NOT_AUTHORIZED", ex.getCode());
		verify(pocketUserService, never()).save(any());
	}

	@Test
	@DisplayName("Accept invitation fails if invitation has expired (lazy expiration updates status)")
	void testAcceptInvitationExpired() {
		Long userId = 100L;
		Long invitationId = 1L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setInvitedUserId(userId);
		invitation.setStatus("pending");
		invitation.setExpiresAt(LocalDateTime.now().minusDays(1)); // Expired yesterday

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);
		when(invitationMapper.updateById(any(PocketInvitation.class))).thenReturn(1);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.acceptInvitation(userId, invitationId));
		assertEquals("INVITATION_EXPIRED", ex.getCode());
		assertEquals("expired", invitation.getStatus());
		assertNotNull(invitation.getRespondedAt());

		// Ensure no membership was created
		verify(pocketUserService, never()).save(any());
	}

	@Test
	@DisplayName("Accept invitation fails if already in terminal status (accepted, rejected, cancelled, expired)")
	void testAcceptInvitationAlreadyTerminal() {
		Long userId = 100L;
		Long invitationId = 1L;

		for (String terminalStatus : List.of("accepted", "rejected", "cancelled", "expired")) {
			PocketInvitation invitation = new PocketInvitation();
			invitation.setId(invitationId);
			invitation.setInvitedUserId(userId);
			invitation.setStatus(terminalStatus);

			when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);

			BusinessException ex = assertThrows(BusinessException.class, () ->
					invitationService.acceptInvitation(userId, invitationId));
			assertEquals("INVALID_INVITATION_STATUS", ex.getCode());
			verify(pocketUserService, never()).save(any());
		}
	}

	@Test
	@DisplayName("Accept invitation fails if user is already a member of the pocket")
	void testAcceptInvitationAlreadyMember() {
		Long userId = 100L;
		Long invitationId = 1L;
		Long pocketId = 50L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setPocketId(pocketId);
		invitation.setInvitedUserId(userId);
		invitation.setStatus("pending");
		invitation.setExpiresAt(LocalDateTime.now().plusDays(5));

		PocketUser existingMembership = new PocketUser();
		existingMembership.setPocketId(pocketId);
		existingMembership.setUserId(userId);

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);
		when(pocketUserService.listByPocketId(pocketId)).thenReturn(List.of(existingMembership));

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.acceptInvitation(userId, invitationId));
		assertEquals("ALREADY_MEMBER", ex.getCode());
		verify(pocketUserService, never()).save(any());
	}

	@Test
	@DisplayName("Reject invitation sets status to rejected and notifies inviter")
	void testRejectInvitationSuccess() {
		Long userId = 100L;
		Long invitationId = 1L;
		Long pocketId = 50L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setPocketId(pocketId);
		invitation.setInvitedUserId(userId);
		invitation.setInvitedBy(200L);
		invitation.setStatus("pending");
		invitation.setExpiresAt(LocalDateTime.now().plusDays(5));

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);
		when(invitationMapper.updateById(any(PocketInvitation.class))).thenReturn(1);

		Pocket pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setName("Vacation Fund");
		when(pocketService.getById(pocketId)).thenReturn(pocket);

		PocketInvitation result = invitationService.rejectInvitation(userId, invitationId);

		assertEquals("rejected", result.getStatus());
		assertNotNull(result.getRespondedAt());
		verify(notificationHelper).notifyInvitationRejected(eq(200L), eq(userId), eq("Vacation Fund"), eq(pocketId));
	}

	@Test
	@DisplayName("Reject invitation fails if user is not the intended invitee")
	void testRejectInvitationUnauthorized() {
		Long userId = 100L;
		Long invitationId = 1L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setInvitedUserId(300L); // Different user
		invitation.setStatus("pending");

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.rejectInvitation(userId, invitationId));
		assertEquals("NOT_AUTHORIZED", ex.getCode());
	}

	@Test
	@DisplayName("Cancel invitation preserves record and sets status to cancelled")
	void testCancelInvitationByInviter() {
		Long inviterId = 200L;
		Long invitationId = 1L;
		Long pocketId = 50L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setPocketId(pocketId);
		invitation.setInvitedUserId(100L);
		invitation.setInvitedBy(inviterId);
		invitation.setStatus("pending");

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);
		when(invitationMapper.updateById(any(PocketInvitation.class))).thenReturn(1);

		PocketInvitation result = invitationService.cancelInvitation(inviterId, invitationId);

		assertEquals("cancelled", result.getStatus());
		assertNotNull(result.getRespondedAt());
		// Ensure it was NOT deleted
		verify(invitationMapper, never()).deleteById(any(Long.class));
	}

	@Test
	@DisplayName("Cancel invitation by unauthorized user throws NOT_AUTHORIZED")
	void testCancelInvitationUnauthorized() {
		Long strangerId = 999L;
		Long invitationId = 1L;
		Long pocketId = 50L;

		PocketInvitation invitation = new PocketInvitation();
		invitation.setId(invitationId);
		invitation.setPocketId(pocketId);
		invitation.setInvitedUserId(100L);
		invitation.setInvitedBy(200L);
		invitation.setStatus("pending");

		Pocket pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setUserId(200L); // Owner is 200

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(invitation);
		when(pocketService.getById(pocketId)).thenReturn(pocket);
		when(pocketUserService.listByPocketId(pocketId)).thenReturn(Collections.emptyList());

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.cancelInvitation(strangerId, invitationId));
		assertEquals("NOT_AUTHORIZED", ex.getCode());
	}

	@Test
	@DisplayName("Query listing displays effective expired status for past expires_at")
	void testListEffectiveExpiredStatus() {
		Long userId = 100L;

		PocketInvitation activeInv = new PocketInvitation();
		activeInv.setId(1L);
		activeInv.setStatus("pending");
		activeInv.setExpiresAt(LocalDateTime.now().plusDays(2));

		PocketInvitation expiredInv = new PocketInvitation();
		expiredInv.setId(2L);
		expiredInv.setStatus("pending");
		expiredInv.setExpiresAt(LocalDateTime.now().minusDays(1)); // Past expires_at

		when(invitationMapper.selectList(any())).thenReturn(List.of(activeInv, expiredInv));

		List<PocketInvitation> result = invitationService.listByInvitedUserId(userId);

		assertEquals(2, result.size());
		assertEquals("pending", result.get(0).getStatus());
		assertEquals("expired", result.get(1).getStatus()); // Marked effectively expired
	}

	@Test
	@DisplayName("Concurrent acceptance conflict: second attempt after row-lock sees 'accepted' status and is rejected")
	void testConcurrentAcceptanceConflictDetectedViaStatusAfterRowLock() {
		Long userId = 100L;
		Long invitationId = 1L;

		// The row locked by the second transaction has already been updated to 'accepted' by the first transaction
		PocketInvitation alreadyAccepted = new PocketInvitation();
		alreadyAccepted.setId(invitationId);
		alreadyAccepted.setInvitedUserId(userId);
		alreadyAccepted.setStatus("accepted");

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(alreadyAccepted);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.acceptInvitation(userId, invitationId));

		assertEquals("INVALID_INVITATION_STATUS", ex.getCode());
		verify(pocketUserService, never()).save(any());
	}

	@Test
	@DisplayName("Concurrent cancellation wins: acceptance attempt after row-lock sees 'cancelled' status and is rejected")
	void testConcurrentCancellationWinsOverAcceptance() {
		Long userId = 100L;
		Long invitationId = 1L;

		// The row locked by the acceptance transaction has already been updated to 'cancelled'
		PocketInvitation cancelledInvitation = new PocketInvitation();
		cancelledInvitation.setId(invitationId);
		cancelledInvitation.setInvitedUserId(userId);
		cancelledInvitation.setStatus("cancelled");

		when(invitationMapper.selectForUpdate(invitationId)).thenReturn(cancelledInvitation);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				invitationService.acceptInvitation(userId, invitationId));

		assertEquals("INVALID_INVITATION_STATUS", ex.getCode());
		verify(pocketUserService, never()).save(any());
	}
}
