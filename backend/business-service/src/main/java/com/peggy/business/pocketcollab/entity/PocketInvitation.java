package com.peggy.business.pocketcollab.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * Invitation to collaborate on a pocket.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_invitations")
public class PocketInvitation extends BaseEntity {

	private Long pocketId;
	private Long invitedUserId;
	private Long invitedBy;
	private Long roleId;
	private String role;
	private String status; // pending, accepted, rejected, cancelled, expired
	private LocalDateTime expiresAt;
	private LocalDateTime respondedAt;
}
