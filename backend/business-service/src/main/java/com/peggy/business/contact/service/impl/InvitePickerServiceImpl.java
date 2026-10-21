package com.peggy.business.contact.service.impl;

import com.peggy.business.client.base.UserClient;
import com.peggy.business.contact.dto.ContactDTO;
import com.peggy.business.contact.dto.InviteCandidateDTO;
import com.peggy.business.contact.entity.RecentInteraction;
import com.peggy.business.contact.service.ContactService;
import com.peggy.business.contact.service.InvitePickerService;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.business.pocketcollab.service.PocketUserService;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
public class InvitePickerServiceImpl implements InvitePickerService {

	private final ContactService contactService;
	private final RecentInteractionService recentInteractionService;
	private final PocketUserService pocketUserService;
	private final PocketInvitationService pocketInvitationService;
	private final UserClient userClient;

	public InvitePickerServiceImpl(
			ContactService contactService,
			RecentInteractionService recentInteractionService,
			@Lazy PocketUserService pocketUserService,
			@Lazy PocketInvitationService pocketInvitationService,
			@Lazy UserClient userClient) {
		this.contactService = contactService;
		this.recentInteractionService = recentInteractionService;
		this.pocketUserService = pocketUserService;
		this.pocketInvitationService = pocketInvitationService;
		this.userClient = userClient;
	}

	@Override
	public List<InviteCandidateDTO> getCandidates(Long userId, String query, Long pocketId, int page, int limit) {
		if (userId == null) {
			return Collections.emptyList();
		}

		int safePage = Math.max(1, page);
		int safeLimit = Math.max(1, Math.min(limit, 50));

		// 1. Fetch accepted contacts
		List<ContactDTO> contacts = contactService.listContacts(userId, "accepted", null);
		Set<Long> contactUserIds = new HashSet<>();
		Map<Long, ContactDTO> contactMap = new HashMap<>();
		for (ContactDTO c : contacts) {
			contactUserIds.add(c.getContactUserId());
			contactMap.put(c.getContactUserId(), c);
		}

		// 2. Fetch recent interactions
		List<RecentInteraction> interactions = recentInteractionService.getRecentInteractions(userId, 100);
		Map<Long, RecentInteraction> interactionMap = new HashMap<>();
		for (RecentInteraction ri : interactions) {
			interactionMap.put(ri.getOtherUserId(), ri);
		}

		// 3. Combine unique candidate user IDs
		Set<Long> candidateIds = new LinkedHashSet<>();
		candidateIds.addAll(contactUserIds);
		candidateIds.addAll(interactionMap.keySet());

		// 4. Exclude current user
		candidateIds.remove(userId);

		// 5. Exclude users who are blocked
		candidateIds.removeIf(cid -> contactService.isBlocked(userId, cid));

		// 6. If pocketId is specified, exclude existing members and pending invitees
		if (pocketId != null) {
			if (pocketUserService != null) {
				try {
					List<PocketUser> members = pocketUserService.listByPocketId(pocketId);
					if (members != null) {
						for (PocketUser pu : members) {
							candidateIds.remove(pu.getUserId());
						}
					}
				} catch (Exception e) {
					log.warn("Could not check pocket members for pocket {}: {}", pocketId, e.getMessage());
				}
			}

			if (pocketInvitationService != null) {
				try {
					List<PocketInvitation> invitations = pocketInvitationService.listByPocketId(pocketId);
					if (invitations != null) {
						for (PocketInvitation inv : invitations) {
							if ("pending".equalsIgnoreCase(inv.getStatus())) {
								candidateIds.remove(inv.getInvitedUserId());
							}
						}
					}
				} catch (Exception e) {
					log.warn("Could not check pocket invitations for pocket {}: {}", pocketId, e.getMessage());
				}
			}
		}

		// 7. Build candidate DTOs with calculated scores
		List<InviteCandidateDTO> candidateList = new ArrayList<>();
		for (Long candidateId : candidateIds) {
			boolean isContact = contactUserIds.contains(candidateId);
			RecentInteraction ri = interactionMap.get(candidateId);
			LocalDateTime lastInteractedAt = (ri != null) ? ri.getLastInteractedAt() : null;
			Integer interactionCount = (ri != null && ri.getInteractionCount() != null) ? ri.getInteractionCount() : 0;
			double score = recentInteractionService.calculateScore(
					(ri != null) ? ri.getScore() : null,
					lastInteractedAt,
					isContact
			);

			String displayName = "User " + candidateId;
			String userCode = "US-" + candidateId;
			String email = null;

			ContactDTO cDto = contactMap.get(candidateId);
			if (cDto != null) {
				if (cDto.getDisplayName() != null) displayName = cDto.getDisplayName();
				if (cDto.getUserCode() != null) userCode = cDto.getUserCode();
				if (cDto.getEmail() != null) email = cDto.getEmail();
			} else {
				try {
					if (userClient != null) {
						BaseResponse<UserDto> resp = userClient.getById(candidateId);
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
			}

			candidateList.add(InviteCandidateDTO.builder()
					.userId(candidateId)
					.displayName(displayName)
					.userCode(userCode)
					.email(email)
					.avatarUrl(null)
					.isContact(isContact)
					.lastInteractedAt(lastInteractedAt)
					.interactionCount(interactionCount)
					.score(score)
					.build());
		}

		// 8. Filter by query if supplied
		if (query != null && !query.isBlank()) {
			String q = query.trim().toLowerCase();
			candidateList = candidateList.stream()
					.filter(c -> (c.getDisplayName() != null && c.getDisplayName().toLowerCase().contains(q))
							|| (c.getUserCode() != null && c.getUserCode().toLowerCase().contains(q))
							|| (c.getEmail() != null && c.getEmail().toLowerCase().contains(q)))
					.collect(Collectors.toList());
		}

		// 9. Deterministic sorting: score DESC, lastInteractedAt DESC nulls last, userId ASC
		candidateList.sort((a, b) -> {
			int scoreCompare = Double.compare(b.getScore(), a.getScore());
			if (scoreCompare != 0) {
				return scoreCompare;
			}
			if (a.getLastInteractedAt() != null && b.getLastInteractedAt() != null) {
				int timeCompare = b.getLastInteractedAt().compareTo(a.getLastInteractedAt());
				if (timeCompare != 0) {
					return timeCompare;
				}
			} else if (a.getLastInteractedAt() != null) {
				return -1;
			} else if (b.getLastInteractedAt() != null) {
				return 1;
			}
			return Long.compare(a.getUserId(), b.getUserId());
		});

		// 10. Paginate
		int startIndex = (safePage - 1) * safeLimit;
		if (startIndex >= candidateList.size()) {
			return Collections.emptyList();
		}
		int endIndex = Math.min(startIndex + safeLimit, candidateList.size());
		return candidateList.subList(startIndex, endIndex);
	}
}
