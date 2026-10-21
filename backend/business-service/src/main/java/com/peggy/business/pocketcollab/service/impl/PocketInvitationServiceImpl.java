package com.peggy.business.pocketcollab.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketInvitationMapper;
import com.peggy.business.pocketcollab.service.PocketInvitationNotificationHelper;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.business.pocketcollab.service.PocketRoleService;
import com.peggy.business.pocketcollab.service.PocketUserService;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class PocketInvitationServiceImpl
		extends ServiceImpl<PocketInvitationMapper, PocketInvitation>
		implements PocketInvitationService {

	private final PocketUserService pocketUserService;
	private final PocketRoleService pocketRoleService;
	private final PocketService pocketService;
	private final PocketInvitationNotificationHelper notificationHelper;
	private final com.peggy.business.contact.service.RecentInteractionService recentInteractionService;

	public PocketInvitationServiceImpl(
			PocketUserService pocketUserService,
			PocketRoleService pocketRoleService,
			@Lazy PocketService pocketService,
			PocketInvitationNotificationHelper notificationHelper) {
		this(pocketUserService, pocketRoleService, pocketService, notificationHelper, null);
	}

	@org.springframework.beans.factory.annotation.Autowired
	public PocketInvitationServiceImpl(
			PocketUserService pocketUserService,
			PocketRoleService pocketRoleService,
			@Lazy PocketService pocketService,
			PocketInvitationNotificationHelper notificationHelper,
			@org.springframework.beans.factory.annotation.Autowired(required = false) com.peggy.business.contact.service.RecentInteractionService recentInteractionService) {
		this.pocketUserService = pocketUserService;
		this.pocketRoleService = pocketRoleService;
		this.pocketService = pocketService;
		this.notificationHelper = notificationHelper;
		this.recentInteractionService = recentInteractionService;
	}

	@Override
	public List<PocketInvitation> listByPocketId(Long pocketId) {
		List<PocketInvitation> list = baseMapper.selectList(
				new LambdaQueryWrapper<PocketInvitation>().eq(PocketInvitation::getPocketId, pocketId));
		applyEffectiveExpiredStatus(list);
		return list;
	}

	@Override
	public List<PocketInvitation> listByPocketId(Long userId, Long pocketId) {
		requirePocketOwnerOrAdmin(userId, pocketId);
		return listByPocketId(pocketId);
	}

	@Override
	public List<PocketInvitation> listByInvitedUserId(Long userId) {
		List<PocketInvitation> list = baseMapper.selectList(
				new LambdaQueryWrapper<PocketInvitation>().eq(PocketInvitation::getInvitedUserId, userId));
		applyEffectiveExpiredStatus(list);
		return list;
	}

	@Override
	public List<PocketInvitation> listByInvitedBy(Long userId) {
		List<PocketInvitation> list = baseMapper.selectList(
				new LambdaQueryWrapper<PocketInvitation>().eq(PocketInvitation::getInvitedBy, userId));
		applyEffectiveExpiredStatus(list);
		return list;
	}

	@Override
	public PocketInvitation getInvitationById(Long userId, Long invitationId) {
		PocketInvitation invitation = getById(invitationId);
		if (invitation == null) {
			throw new BusinessException("INVITATION_NOT_FOUND", "Invitation not found: " + invitationId);
		}

		boolean isAuthorized = userId.equals(invitation.getInvitedUserId()) || userId.equals(invitation.getInvitedBy());
		if (!isAuthorized) {
			Pocket pocket = pocketService.getById(invitation.getPocketId());
			if (pocket != null && userId.equals(pocket.getUserId())) {
				isAuthorized = true;
			} else if (isUserPocketAdmin(userId, invitation.getPocketId())) {
				isAuthorized = true;
			}
		}

		if (!isAuthorized) {
			throw new BusinessException("NOT_AUTHORIZED", "Not authorized to access invitation: " + invitationId);
		}

		applyEffectiveExpiredStatus(List.of(invitation));
		return invitation;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public PocketInvitation acceptInvitation(Long userId, Long invitationId) {
		// 1. Lock row
		PocketInvitation invitation = baseMapper.selectForUpdate(invitationId);
		if (invitation == null) {
			throw new BusinessException("INVITATION_NOT_FOUND", "Invitation not found: " + invitationId);
		}

		// 2. Ensure intended invitee
		if (!invitation.getInvitedUserId().equals(userId)) {
			throw new BusinessException("NOT_AUTHORIZED", "You are not the intended invitee of this invitation");
		}

		// 3. Ensure status is pending
		if (!"pending".equalsIgnoreCase(invitation.getStatus())) {
			throw new BusinessException("INVALID_INVITATION_STATUS", "Invitation is not pending: " + invitation.getStatus());
		}

		// 4. Lazy expiration check
		if (invitation.getExpiresAt() != null && LocalDateTime.now().isAfter(invitation.getExpiresAt())) {
			invitation.setStatus("expired");
			invitation.setRespondedAt(LocalDateTime.now());
			updateById(invitation);
			throw new BusinessException("INVITATION_EXPIRED", "Invitation has expired");
		}

		// 5. Verify user is not already a member
		List<PocketUser> memberships = pocketUserService.listByPocketId(invitation.getPocketId());
		boolean alreadyMember = memberships != null && memberships.stream().anyMatch(m -> userId.equals(m.getUserId()));
		if (alreadyMember) {
			throw new BusinessException("ALREADY_MEMBER", "User is already a member of this pocket");
		}

		// 6. Create pocket membership using assigned role
		PocketUser member = new PocketUser();
		member.setUserId(userId);
		member.setPocketId(invitation.getPocketId());
		member.setRoleId(invitation.getRoleId());
		pocketUserService.save(member);

		// 7. Update invitation to accepted
		invitation.setStatus("accepted");
		invitation.setRespondedAt(LocalDateTime.now());
		updateById(invitation);

		// 8. Record recent interaction (bidirectional)
		if (recentInteractionService != null) {
			recentInteractionService.recordInteraction(
					userId,
					invitation.getInvitedBy(),
					com.peggy.business.contact.dto.InteractionEventType.POCKET_INVITATION_ACCEPTED
			);
		}

		// 9. Post-commit in-app notification to inviter / pocket owner
		Pocket pocket = pocketService.getById(invitation.getPocketId());
		String pocketName = (pocket != null && pocket.getName() != null) ? pocket.getName() : "Shared Pocket";
		notificationHelper.notifyInvitationAccepted(invitation.getInvitedBy(), userId, pocketName, invitation.getPocketId());

		return invitation;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public PocketInvitation rejectInvitation(Long userId, Long invitationId) {
		PocketInvitation invitation = baseMapper.selectForUpdate(invitationId);
		if (invitation == null) {
			throw new BusinessException("INVITATION_NOT_FOUND", "Invitation not found: " + invitationId);
		}

		if (!invitation.getInvitedUserId().equals(userId)) {
			throw new BusinessException("NOT_AUTHORIZED", "You are not the intended invitee of this invitation");
		}

		if (!"pending".equalsIgnoreCase(invitation.getStatus())) {
			throw new BusinessException("INVALID_INVITATION_STATUS", "Invitation is not pending: " + invitation.getStatus());
		}

		if (invitation.getExpiresAt() != null && LocalDateTime.now().isAfter(invitation.getExpiresAt())) {
			invitation.setStatus("expired");
			invitation.setRespondedAt(LocalDateTime.now());
			updateById(invitation);
			throw new BusinessException("INVITATION_EXPIRED", "Invitation has expired");
		}

		invitation.setStatus("rejected");
		invitation.setRespondedAt(LocalDateTime.now());
		updateById(invitation);

		Pocket pocket = pocketService.getById(invitation.getPocketId());
		String pocketName = (pocket != null && pocket.getName() != null) ? pocket.getName() : "Shared Pocket";
		notificationHelper.notifyInvitationRejected(invitation.getInvitedBy(), userId, pocketName, invitation.getPocketId());

		return invitation;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public PocketInvitation cancelInvitation(Long userId, Long invitationId) {
		PocketInvitation invitation = baseMapper.selectForUpdate(invitationId);
		if (invitation == null) {
			throw new BusinessException("INVITATION_NOT_FOUND", "Invitation not found: " + invitationId);
		}

		boolean isInviter = userId.equals(invitation.getInvitedBy());
		boolean isOwner = false;
		boolean isAdmin = false;

		if (!isInviter) {
			Pocket pocket = pocketService.getById(invitation.getPocketId());
			isOwner = (pocket != null && userId.equals(pocket.getUserId()));
			if (!isOwner) {
				isAdmin = isUserPocketAdmin(userId, invitation.getPocketId());
			}
		}

		if (!isInviter && !isOwner && !isAdmin) {
			throw new BusinessException("NOT_AUTHORIZED", "Not authorized to cancel this invitation: " + invitationId);
		}

		if (!"pending".equalsIgnoreCase(invitation.getStatus())) {
			throw new BusinessException("INVALID_INVITATION_STATUS", "Invitation is not pending: " + invitation.getStatus());
		}

		invitation.setStatus("cancelled");
		invitation.setRespondedAt(LocalDateTime.now());
		updateById(invitation);

		return invitation;
	}

	private void requirePocketOwnerOrAdmin(Long userId, Long pocketId) {
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found: " + pocketId);
		}
		if (userId.equals(pocket.getUserId())) {
			return;
		}
		if (isUserPocketAdmin(userId, pocketId)) {
			return;
		}
		throw new BusinessException("NOT_AUTHORIZED", "Not authorized to access invitations for pocket: " + pocketId);
	}

	private boolean isUserPocketAdmin(Long userId, Long pocketId) {
		List<PocketUser> memberships = pocketUserService.listByPocketId(pocketId);
		if (memberships == null) {
			return false;
		}
		for (PocketUser m : memberships) {
			if (userId.equals(m.getUserId()) && m.getRoleId() != null) {
				PocketRole role = pocketRoleService.getById(m.getRoleId());
				if (role != null && ("admin".equalsIgnoreCase(role.getName()) || "owner".equalsIgnoreCase(role.getName()))) {
					return true;
				}
			}
		}
		return false;
	}

	private void applyEffectiveExpiredStatus(List<PocketInvitation> list) {
		if (list == null) {
			return;
		}
		LocalDateTime now = LocalDateTime.now();
		for (PocketInvitation inv : list) {
			if ("pending".equalsIgnoreCase(inv.getStatus())
					&& inv.getExpiresAt() != null
					&& now.isAfter(inv.getExpiresAt())) {
				inv.setStatus("expired");
			}
		}
	}
}
