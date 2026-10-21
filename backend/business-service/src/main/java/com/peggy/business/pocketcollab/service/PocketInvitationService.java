package com.peggy.business.pocketcollab.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.pocketcollab.entity.PocketInvitation;

import java.util.List;

public interface PocketInvitationService extends IService<PocketInvitation> {

	List<PocketInvitation> listByPocketId(Long pocketId);

	List<PocketInvitation> listByPocketId(Long userId, Long pocketId);

	List<PocketInvitation> listByInvitedUserId(Long userId);

	List<PocketInvitation> listByInvitedBy(Long userId);

	PocketInvitation getInvitationById(Long userId, Long invitationId);

	PocketInvitation acceptInvitation(Long userId, Long invitationId);

	PocketInvitation rejectInvitation(Long userId, Long invitationId);

	PocketInvitation cancelInvitation(Long userId, Long invitationId);
}
