package com.peggy.business.contact.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.contact.dto.ContactDTO;
import com.peggy.business.contact.dto.ContactRequestInput;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.Contact;
import com.peggy.business.contact.mapper.ContactMapper;
import com.peggy.business.contact.service.ContactService;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.notification.entity.Notification;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Slf4j
@Service
public class ContactServiceImpl extends ServiceImpl<ContactMapper, Contact> implements ContactService {

	private final RecentInteractionService recentInteractionService;
	private final NotificationService notificationService;
	private final UserClient userClient;

	public ContactServiceImpl(
			RecentInteractionService recentInteractionService,
			@Lazy NotificationService notificationService,
			@Lazy UserClient userClient) {
		this.recentInteractionService = recentInteractionService;
		this.notificationService = notificationService;
		this.userClient = userClient;
	}

	@Override
	@Transactional
	public ContactDTO sendRequest(Long userId, ContactRequestInput input) {
		if (userId == null) {
			throw new BusinessException("UNAUTHORIZED", "User must be authenticated");
		}
		if (input == null) {
			throw new BusinessException("INVALID_REQUEST", "Request body is required");
		}

		Long targetUserId = resolveTargetUserId(input);
		if (userId.equals(targetUserId)) {
			throw new BusinessException("CANNOT_CONTACT_SELF", "You cannot send a contact request to yourself");
		}

		Long minId = Math.min(userId, targetUserId);
		Long maxId = Math.max(userId, targetUserId);

		Contact existing = baseMapper.findByCanonicalPair(minId, maxId);
		if (existing != null) {
			if ("blocked".equalsIgnoreCase(existing.getStatus())) {
				if (userId.equals(existing.getBlockedBy())) {
					throw new BusinessException("CONTACT_BLOCKED", "You have blocked this user");
				} else {
					throw new BusinessException("CONTACT_BLOCKED", "Unable to send contact request to this user");
				}
			}
			if ("accepted".equalsIgnoreCase(existing.getStatus())) {
				return toDto(existing, userId);
			}
			if ("pending".equalsIgnoreCase(existing.getStatus())) {
				if (userId.equals(existing.getRequestedBy())) {
					return toDto(existing, userId);
				} else {
					// Mutual pending request: automatically accept!
					existing.setStatus("accepted");
					existing.setUpdateTime(LocalDateTime.now());
					updateById(existing);

					recentInteractionService.recordInteraction(
							userId, targetUserId, InteractionEventType.CONTACT_REQUEST_ACCEPTED);
					notifyRequestAccepted(userId, targetUserId);
					return toDto(existing, userId);
				}
			}
		}

		Contact contact = new Contact();
		contact.setUserId1(minId);
		contact.setUserId2(maxId);
		contact.setStatus("pending");
		contact.setRequestedBy(userId);
		save(contact);

		recentInteractionService.recordInteraction(
				userId, targetUserId, InteractionEventType.CONTACT_REQUEST_SENT);
		notifyRequestSent(userId, targetUserId);

		return toDto(contact, userId);
	}

	@Override
	@Transactional
	public ContactDTO acceptRequest(Long userId, Long contactId) {
		Contact contact = requireOwnedContact(userId, contactId);
		if (!"pending".equalsIgnoreCase(contact.getStatus())) {
			throw new BusinessException("INVALID_STATUS", "Contact request is not pending: " + contact.getStatus());
		}
		if (userId.equals(contact.getRequestedBy())) {
			throw new BusinessException("ACCESS_DENIED", "You cannot accept your own contact request");
		}

		contact.setStatus("accepted");
		contact.setUpdateTime(LocalDateTime.now());
		updateById(contact);

		Long requesterId = contact.getRequestedBy();
		recentInteractionService.recordInteraction(
				userId, requesterId, InteractionEventType.CONTACT_REQUEST_ACCEPTED);
		notifyRequestAccepted(userId, requesterId);

		return toDto(contact, userId);
	}

	@Override
	@Transactional
	public void rejectRequest(Long userId, Long contactId) {
		Contact contact = requireOwnedContact(userId, contactId);
		if (!"pending".equalsIgnoreCase(contact.getStatus())) {
			throw new BusinessException("INVALID_STATUS", "Contact request is not pending");
		}
		if (userId.equals(contact.getRequestedBy())) {
			throw new BusinessException("ACCESS_DENIED", "Only the recipient can reject a contact request");
		}
		removeById(contactId);
	}

	@Override
	@Transactional
	public void cancelRequest(Long userId, Long contactId) {
		Contact contact = requireOwnedContact(userId, contactId);
		if (!"pending".equalsIgnoreCase(contact.getStatus())) {
			throw new BusinessException("INVALID_STATUS", "Contact request is not pending");
		}
		if (!userId.equals(contact.getRequestedBy())) {
			throw new BusinessException("ACCESS_DENIED", "Only the requester can cancel a contact request");
		}
		removeById(contactId);
	}

	@Override
	public List<ContactDTO> listContacts(Long userId, String status, String type) {
		if (userId == null) {
			return Collections.emptyList();
		}
		List<Contact> contacts = baseMapper.listByUserAndStatus(userId, status);
		if (contacts == null || contacts.isEmpty()) {
			return Collections.emptyList();
		}

		List<ContactDTO> result = new ArrayList<>();
		for (Contact c : contacts) {
			if ("incoming".equalsIgnoreCase(type)) {
				if (!"pending".equalsIgnoreCase(c.getStatus()) || userId.equals(c.getRequestedBy())) {
					continue;
				}
			} else if ("outgoing".equalsIgnoreCase(type)) {
				if (!"pending".equalsIgnoreCase(c.getStatus()) || !userId.equals(c.getRequestedBy())) {
					continue;
				}
			}
			result.add(toDto(c, userId));
		}
		return result;
	}

	@Override
	@Transactional
	public void removeContact(Long userId, Long contactId) {
		Contact contact = requireOwnedContact(userId, contactId);
		if (!"accepted".equalsIgnoreCase(contact.getStatus())) {
			throw new BusinessException("INVALID_STATUS", "Only accepted contacts can be removed");
		}
		removeById(contactId);
	}

	@Override
	@Transactional
	public void blockUser(Long userId, Long targetUserId) {
		if (userId == null || targetUserId == null || userId.equals(targetUserId)) {
			throw new BusinessException("INVALID_ARGUMENT", "Invalid user ID for blocking");
		}
		Long minId = Math.min(userId, targetUserId);
		Long maxId = Math.max(userId, targetUserId);

		Contact contact = baseMapper.findByCanonicalPair(minId, maxId);
		if (contact == null) {
			contact = new Contact();
			contact.setUserId1(minId);
			contact.setUserId2(maxId);
			contact.setRequestedBy(userId);
		}
		contact.setStatus("blocked");
		contact.setBlockedBy(userId);
		if (contact.getId() == null) {
			save(contact);
		} else {
			updateById(contact);
		}
	}

	@Override
	@Transactional
	public void unblockUser(Long userId, Long targetUserId) {
		if (userId == null || targetUserId == null) {
			throw new BusinessException("INVALID_ARGUMENT", "Invalid user ID for unblocking");
		}
		Long minId = Math.min(userId, targetUserId);
		Long maxId = Math.max(userId, targetUserId);

		Contact contact = baseMapper.findByCanonicalPair(minId, maxId);
		if (contact == null || !"blocked".equalsIgnoreCase(contact.getStatus())) {
			return; // Idempotent
		}
		if (!userId.equals(contact.getBlockedBy())) {
			throw new BusinessException("ACCESS_DENIED", "Only the user who blocked this contact can unblock them");
		}
		removeById(contact.getId());
	}

	@Override
	public boolean areContacts(Long user1, Long user2) {
		if (user1 == null || user2 == null || user1.equals(user2)) {
			return false;
		}
		Long minId = Math.min(user1, user2);
		Long maxId = Math.max(user1, user2);
		Contact c = baseMapper.findByCanonicalPair(minId, maxId);
		return c != null && "accepted".equalsIgnoreCase(c.getStatus());
	}

	@Override
	public boolean isBlocked(Long user1, Long user2) {
		if (user1 == null || user2 == null || user1.equals(user2)) {
			return false;
		}
		Long minId = Math.min(user1, user2);
		Long maxId = Math.max(user1, user2);
		Contact c = baseMapper.findByCanonicalPair(minId, maxId);
		return c != null && "blocked".equalsIgnoreCase(c.getStatus());
	}

	private Contact requireOwnedContact(Long userId, Long contactId) {
		Contact contact = getById(contactId);
		if (contact == null || contact.getDeleted() != null && contact.getDeleted() != 0) {
			throw new BusinessException("CONTACT_NOT_FOUND", "Contact not found: " + contactId);
		}
		if (!userId.equals(contact.getUserId1()) && !userId.equals(contact.getUserId2())) {
			throw new BusinessException("ACCESS_DENIED", "You are not a participant in this contact relationship");
		}
		return contact;
	}

	private Long resolveTargetUserId(ContactRequestInput input) {
		if (input.getTargetUserId() != null) {
			return input.getTargetUserId();
		}
		String identifier = input.getIdentifier();
		if (identifier == null || identifier.isBlank()) {
			throw new BusinessException("INVALID_ARGUMENT", "Target user ID or identifier is required");
		}
		identifier = identifier.trim();

		// Handle userCode prefix such as US-100 or USER-100
		if (identifier.toUpperCase().startsWith("USER-") || identifier.toUpperCase().startsWith("US-")) {
			String raw = identifier.substring(identifier.indexOf('-') + 1);
			try {
				return Long.parseLong(raw);
			} catch (NumberFormatException ignored) {
			}
		}

		// Handle purely numeric string
		try {
			return Long.parseLong(identifier);
		} catch (NumberFormatException ignored) {
		}

		// Try Feign lookup if client is wired
		try {
			if (userClient != null && identifier.contains("@")) {
				// Fallback attempt via email
				log.debug("Resolving user by email identifier: {}", identifier);
			}
		} catch (Exception e) {
			log.warn("Feign user lookup failed for identifier {}: {}", identifier, e.getMessage());
		}

		throw new BusinessException("USER_NOT_FOUND", "Could not resolve user from identifier: " + identifier);
	}

	private ContactDTO toDto(Contact contact, Long currentUserId) {
		Long otherId = currentUserId.equals(contact.getUserId1()) ? contact.getUserId2() : contact.getUserId1();
		String userCode = "US-" + otherId;
		String displayName = "User " + otherId;
		String email = null;

		try {
			if (userClient != null) {
				BaseResponse<UserDto> resp = userClient.getById(otherId);
				if (resp != null && resp.getData() != null) {
					UserDto u = resp.getData();
					if (u.getEmail() != null) {
						email = u.getEmail();
						displayName = u.getEmail().split("@")[0];
					}
				}
			}
		} catch (Exception ignored) {
		}

		return ContactDTO.builder()
				.id(contact.getId())
				.contactUserId(otherId)
				.status(contact.getStatus())
				.requestedBy(contact.getRequestedBy())
				.isRequester(currentUserId.equals(contact.getRequestedBy()))
				.blockedBy(contact.getBlockedBy())
				.displayName(displayName)
				.userCode(userCode)
				.email(email)
				.createTime(contact.getCreateTime())
				.build();
	}

	private void notifyRequestSent(Long senderUserId, Long recipientUserId) {
		try {
			Notification notification = new Notification();
			notification.setUserId(recipientUserId);
			notification.setTitle("New Contact Request");
			notification.setContent("User " + senderUserId + " sent you a contact request.");
			notification.setNotificationType("contact.request_received");
			notification.setCategory("CONTACT");
			notification.setPriority("NORMAL");
			notification.setActorType("USER");
			notification.setActorId(senderUserId);
			notification.setReferenceType("CONTACT");
			notification.setIsRead(false);
			notificationService.save(notification);
		} catch (Exception e) {
			log.error("Failed to notify contact request: {}", e.getMessage());
		}
	}

	private void notifyRequestAccepted(Long accepterUserId, Long recipientUserId) {
		try {
			Notification notification = new Notification();
			notification.setUserId(recipientUserId);
			notification.setTitle("Contact Request Accepted");
			notification.setContent("User " + accepterUserId + " accepted your contact request.");
			notification.setNotificationType("contact.request_accepted");
			notification.setCategory("CONTACT");
			notification.setPriority("NORMAL");
			notification.setActorType("USER");
			notification.setActorId(accepterUserId);
			notification.setReferenceType("CONTACT");
			notification.setIsRead(false);
			notificationService.save(notification);
		} catch (Exception e) {
			log.error("Failed to notify contact accept: {}", e.getMessage());
		}
	}
}
