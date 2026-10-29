package com.peggy.base.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * Ephemeral privilege grant or temporal role delegation.
 * Provides time-bound privilege elevation with automated TTL expiry.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("auth_ephemeral_grants")
public class AuthEphemeralGrant extends BaseEntity {

	/**
	 * Type of ephemeral grant: "CAPABILITY" or "ROLE_DELEGATION"
	 */
	private String grantType;

	/**
	 * Username of the admin/operator receiving the elevated grant
	 */
	private String granteeUsername;

	/**
	 * Target capability ID (if grantType is CAPABILITY)
	 */
	private Long capabilityId;

	/**
	 * Target capability code, e.g. "reports:export", "data_quality:reconcile"
	 */
	private String capabilityCode;

	/**
	 * Target role template ID (if grantType is ROLE_DELEGATION)
	 */
	private Long roleTemplateId;

	/**
	 * Target role name, e.g. "FINANCE_AUDITOR", "OPERATIONS_MODERATOR"
	 */
	private String roleName;

	/**
	 * Status: "ACTIVE", "EXPIRED", "REVOKED"
	 */
	private String status;

	/**
	 * Configured duration in seconds (e.g. 7200 for 2 hours)
	 */
	private Long ttlSeconds;

	/**
	 * Activation timestamp
	 */
	private LocalDateTime startsAt;

	/**
	 * Expiration timestamp
	 */
	private LocalDateTime expiresAt;

	/**
	 * Mandatory business justification (e.g. "Q3 External Financial Audit Review Window")
	 */
	private String justification;

	/**
	 * Admin username who issued the grant
	 */
	private String grantedBy;

	/**
	 * Admin username who revoked the grant early (if revoked)
	 */
	private String revokedBy;

	/**
	 * Early revocation timestamp
	 */
	private LocalDateTime revokedAt;

	/**
	 * Reason for manual early revocation
	 */
	private String revocationReason;
}
