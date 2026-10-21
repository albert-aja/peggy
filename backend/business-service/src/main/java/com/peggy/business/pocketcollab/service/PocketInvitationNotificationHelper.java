package com.peggy.business.pocketcollab.service;

import com.peggy.business.notification.entity.Notification;
import com.peggy.business.notification.service.NotificationService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * Handles transactional and post-commit in-app notifications for pocket invitation lifecycle events.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PocketInvitationNotificationHelper {

	private final NotificationService notificationService;

	public void notifyInvitationCreated(Long inviteeUserId, String pocketName, Long pocketId, Long invitationId) {
		String title = "Pocket Invitation";
		String content = String.format("You have been invited to join the shared pocket '%s'.", pocketName);
		sendPostCommit(inviteeUserId, title, content, "pocket.invitation_received", pocketId);
	}

	public void notifyInvitationAccepted(Long inviterUserId, Long memberUserId, String pocketName, Long pocketId) {
		String title = "Invitation Accepted";
		String content = String.format("User %d accepted your invitation to join pocket '%s'.", memberUserId, pocketName);
		sendPostCommit(inviterUserId, title, content, "pocket.invitation_accepted", pocketId);
	}

	public void notifyInvitationRejected(Long inviterUserId, Long memberUserId, String pocketName, Long pocketId) {
		String title = "Invitation Rejected";
		String content = String.format("User %d declined your invitation to join pocket '%s'.", memberUserId, pocketName);
		sendPostCommit(inviterUserId, title, content, "pocket.invitation_rejected", pocketId);
	}

	private void sendPostCommit(Long recipientUserId, String title, String content, String type, Long pocketId) {
		if (TransactionSynchronizationManager.isActualTransactionActive()) {
			TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
				@Override
				public void afterCommit() {
					dispatch(recipientUserId, title, content, type, pocketId);
				}
			});
		} else {
			dispatch(recipientUserId, title, content, type, pocketId);
		}
	}

	private void dispatch(Long recipientUserId, String title, String content, String type, Long pocketId) {
		try {
			Notification notification = new Notification();
			notification.setUserId(recipientUserId);
			notification.setTitle(title);
			notification.setContent(content);
			notification.setIsRead(false);
			notification.setNotificationType(type);
			notification.setCategory("POCKET");
			notification.setPriority("HIGH");
			notification.setReferenceType("POCKET");
			notification.setReferenceId(pocketId);
			notificationService.save(notification);
		} catch (Exception e) {
			// Per requirements: If notification creation fails after the primary transaction commits,
			// do not report the pocket creation as rolled back. Handle and log the failure.
			log.error("Failed to persist post-commit in-app notification for user {}: {}", recipientUserId, e.getMessage(), e);
		}
	}
}
