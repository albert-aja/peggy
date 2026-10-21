package com.peggy.business.pocketcollab.service;

import com.peggy.business.notification.entity.Notification;
import com.peggy.business.notification.service.NotificationService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PocketInvitationNotificationTest {

	@Mock
	private NotificationService notificationService;

	@InjectMocks
	private PocketInvitationNotificationHelper helper;

	@Test
	@DisplayName("Notify invitation created dispatches notification without transaction")
	void testNotifyInvitationCreatedDirect() {
		Long inviteeUserId = 300L;
		String pocketName = "Family Trip";

		when(notificationService.save(any(Notification.class))).thenReturn(true);

		helper.notifyInvitationCreated(inviteeUserId, pocketName, 10L, 1L);

		ArgumentCaptor<Notification> captor = ArgumentCaptor.forClass(Notification.class);
		verify(notificationService).save(captor.capture());
		Notification saved = captor.getValue();

		assertEquals(inviteeUserId, saved.getUserId());
		assertEquals("Pocket Invitation", saved.getTitle());
		assertTrue(saved.getContent().contains("Family Trip"));
		assertFalse(saved.getIsRead());
	}

	@Test
	@DisplayName("Notify invitation accepted dispatches notification to inviter")
	void testNotifyInvitationAcceptedDirect() {
		Long inviterUserId = 100L;
		Long memberUserId = 200L;
		String pocketName = "Family Trip";

		when(notificationService.save(any(Notification.class))).thenReturn(true);

		helper.notifyInvitationAccepted(inviterUserId, memberUserId, pocketName, 10L);

		ArgumentCaptor<Notification> captor = ArgumentCaptor.forClass(Notification.class);
		verify(notificationService).save(captor.capture());
		Notification saved = captor.getValue();

		assertEquals(inviterUserId, saved.getUserId());
		assertEquals("Invitation Accepted", saved.getTitle());
		assertTrue(saved.getContent().contains(String.valueOf(memberUserId)));
		assertTrue(saved.getContent().contains("Family Trip"));
	}

	@Test
	@DisplayName("Notification failure does not throw exception or crash caller")
	void testNotificationFailureGraceful() {
		Long inviteeUserId = 300L;
		String pocketName = "Family Trip";

		when(notificationService.save(any(Notification.class))).thenThrow(new RuntimeException("DB Connection timed out"));

		// Must not throw exception
		assertDoesNotThrow(() -> helper.notifyInvitationCreated(inviteeUserId, pocketName, 10L, 1L));
		verify(notificationService).save(any(Notification.class));
	}
}
