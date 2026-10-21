package com.peggy.business.pocket.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.client.base.UserRpcClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.dto.InviteeInputDTO;
import com.peggy.business.pocket.dto.PocketDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.service.PocketInvitationNotificationHelper;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.business.pocketcollab.service.PocketRoleService;
import com.peggy.business.pocketcollab.service.PocketUserService;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

/**
 * Default implementation of {@link PocketService}.
 */
@Slf4j
@Service
public class PocketServiceImpl extends ServiceImpl<PocketMapper, Pocket> implements PocketService {

	private static final Set<String> PERMITTED_INVITATION_ROLES = Set.of(
			"member",
			"editor",
			"viewer",
			"admin"
	);

	private final PocketConverter pocketConverter;
	private final PocketUserService pocketUserService;
	private final PocketRoleService pocketRoleService;
	private final PocketInvitationService pocketInvitationService;
	private final PocketInvitationNotificationHelper notificationHelper;
	private final UserRpcClient userRpcClient;
	private final UserClient userClient;
	private final com.peggy.business.contact.service.RecentInteractionService recentInteractionService;

	public PocketServiceImpl(
			PocketConverter pocketConverter,
			PocketUserService pocketUserService,
			PocketRoleService pocketRoleService,
			@Lazy PocketInvitationService pocketInvitationService,
			PocketInvitationNotificationHelper notificationHelper,
			@Autowired(required = false) UserRpcClient userRpcClient,
			@Autowired(required = false) UserClient userClient) {
		this(pocketConverter, pocketUserService, pocketRoleService, pocketInvitationService, notificationHelper, userRpcClient, userClient, null);
	}

	@Autowired
	public PocketServiceImpl(
			PocketConverter pocketConverter,
			PocketUserService pocketUserService,
			PocketRoleService pocketRoleService,
			@Lazy PocketInvitationService pocketInvitationService,
			PocketInvitationNotificationHelper notificationHelper,
			@Autowired(required = false) UserRpcClient userRpcClient,
			@Autowired(required = false) UserClient userClient,
			@Autowired(required = false) com.peggy.business.contact.service.RecentInteractionService recentInteractionService) {
		this.pocketConverter = pocketConverter;
		this.pocketUserService = pocketUserService;
		this.pocketRoleService = pocketRoleService;
		this.pocketInvitationService = pocketInvitationService;
		this.notificationHelper = notificationHelper;
		this.userRpcClient = userRpcClient;
		this.userClient = userClient;
		this.recentInteractionService = recentInteractionService;
	}

	@Override
	public List<Pocket> listByUserId(Long userId) {
		return lambdaQuery().eq(Pocket::getUserId, userId).list();
	}

	@Override
	public void adjustBalance(Long pocketId, BigDecimal delta) {
		if (delta == null || delta.compareTo(BigDecimal.ZERO) == 0) {
			return;
		}
		Pocket pocket = getById(pocketId);
		if (pocket != null) {
			BigDecimal current = pocket.getBalance() != null ? pocket.getBalance() : BigDecimal.ZERO;
			pocket.setBalance(current.add(delta));
			updateById(pocket);
		}
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public PocketDTO createPocketWithInvitees(Long userId, PocketDTO dto) {
		if (userId == null) {
			throw new BusinessException("UNAUTHORIZED", "User must be authenticated");
		}

		// Validate invitees before any database operations
		List<InviteeInputDTO> inviteeInputs = dto.getInvitees();
		if (inviteeInputs != null && !inviteeInputs.isEmpty()) {
			Set<Long> seenUserIds = new HashSet<>();

			// Pass 1: Local validation (self-invitation, duplicates, permitted roles)
			for (InviteeInputDTO input : inviteeInputs) {
				Long inviteeId = input.getUserId();
				if (inviteeId == null) {
					throw new BusinessException("INVALID_INVITEE", "Invitee user ID cannot be null");
				}
				// Creator cannot invite themselves
				if (inviteeId.equals(userId)) {
					throw new BusinessException("CANNOT_INVITE_SELF", "Creator cannot invite themselves");
				}
				// Reject duplicate invitee user IDs in the same request
				if (!seenUserIds.add(inviteeId)) {
					throw new BusinessException("DUPLICATE_INVITEE", "Duplicate invitee user ID in request: " + inviteeId);
				}
				// Validate permitted invitation roles
				String roleName = input.getRole();
				if (roleName != null && !roleName.isBlank()) {
					String normalizedRole = roleName.trim().toLowerCase();
					if ("owner".equalsIgnoreCase(normalizedRole)) {
						throw new BusinessException("INVALID_ROLE", "Invitee cannot be assigned the owner role");
					}
					if (!PERMITTED_INVITATION_ROLES.contains(normalizedRole)) {
						throw new BusinessException("INVALID_ROLE", "Invalid invitation role: " + roleName);
					}
				}
			}

			// Pass 2: User existence validation
			for (InviteeInputDTO input : inviteeInputs) {
				validateUserExists(input.getUserId());
			}
		}

		// 1. Create the shared pocket
		Pocket entity = pocketConverter.toEntity(dto);
		entity.setId(null);
		entity.setUserId(userId);
		if (entity.getBalance() == null) {
			entity.setBalance(BigDecimal.ZERO);
		}
		save(entity);

		// 2. Create the creator's owner role and owner membership
		PocketRole ownerRole = new PocketRole();
		ownerRole.setPocketId(entity.getId());
		ownerRole.setName("owner");
		pocketRoleService.save(ownerRole);

		PocketUser ownerMembership = new PocketUser();
		ownerMembership.setPocketId(entity.getId());
		ownerMembership.setUserId(userId);
		ownerMembership.setRoleId(ownerRole.getId());
		pocketUserService.save(ownerMembership);

		// 3. Build invitation records for all invitees
		if (inviteeInputs != null && !inviteeInputs.isEmpty()) {
			Map<String, PocketRole> roleMap = new HashMap<>();
			List<PocketInvitation> invitations = new ArrayList<>(inviteeInputs.size());
			LocalDateTime now = LocalDateTime.now();
			LocalDateTime expiresAt = now.plusDays(7);

			for (InviteeInputDTO input : inviteeInputs) {
				String roleName = (input.getRole() != null && !input.getRole().isBlank())
						? input.getRole().trim().toLowerCase()
						: "member";

				PocketRole role = roleMap.computeIfAbsent(roleName, rName -> {
					PocketRole r = new PocketRole();
					r.setPocketId(entity.getId());
					r.setName(rName);
					pocketRoleService.save(r);
					return r;
				});

				PocketInvitation invitation = new PocketInvitation();
				invitation.setPocketId(entity.getId());
				invitation.setInvitedUserId(input.getUserId());
				invitation.setInvitedBy(userId);
				invitation.setRoleId(role.getId());
				invitation.setRole(roleName);
				invitation.setStatus("pending");
				invitation.setExpiresAt(expiresAt);
				invitations.add(invitation);
			}

			// 4. Batch insert invitation records
			pocketInvitationService.saveBatch(invitations);

			// Post-commit notification (triggered only after transaction commit) and recent interaction tracking
			for (PocketInvitation inv : invitations) {
				if (recentInteractionService != null) {
					recentInteractionService.recordInteraction(
							userId,
							inv.getInvitedUserId(),
							com.peggy.business.contact.dto.InteractionEventType.POCKET_INVITATION_SENT
					);
				}
				notificationHelper.notifyInvitationCreated(
						inv.getInvitedUserId(),
						entity.getName() != null ? entity.getName() : "Shared Pocket",
						inv.getPocketId(),
						inv.getId()
				);
			}
		}

		PocketDTO responseDto = pocketConverter.toDto(entity);
		responseDto.setInvitees(inviteeInputs);
		return responseDto;
	}

	private void validateUserExists(Long userId) {
		if (userId == null || userId <= 0) {
			throw new BusinessException("INVALID_INVITEE", "Invalid invitee user ID: " + userId);
		}
		if (userRpcClient != null) {
			try {
				UserDto user = userRpcClient.getUserById(userId);
				if (user != null) {
					return;
				} else {
					throw new BusinessException("USER_NOT_FOUND", "Invitee user not found: " + userId);
				}
			} catch (BusinessException be) {
				throw be;
			} catch (Exception e) {
				log.warn("UserRpcClient lookup failed for user {}: {}", userId, e.getMessage());
			}
		}
		if (userClient != null) {
			try {
				BaseResponse<UserDto> response = userClient.getById(userId);
				if (response != null && response.isSuccess() && response.getData() != null) {
					return;
				} else {
					throw new BusinessException("USER_NOT_FOUND", "Invitee user not found: " + userId);
				}
			} catch (BusinessException be) {
				throw be;
			} catch (Exception e) {
				log.warn("UserClient lookup failed for user {}: {}", userId, e.getMessage());
			}
		}
	}
}
