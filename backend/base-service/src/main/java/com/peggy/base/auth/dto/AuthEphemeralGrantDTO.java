package com.peggy.base.auth.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Data transfer object for temporal privilege elevation grants.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AuthEphemeralGrantDTO implements Serializable {

	private Long id;
	private String grantType;
	private String granteeUsername;
	private Long capabilityId;
	private String capabilityCode;
	private Long roleTemplateId;
	private String roleName;
	private String status;
	private Long ttlSeconds;
	private LocalDateTime startsAt;
	private LocalDateTime expiresAt;
	private String justification;
	private String grantedBy;
	private String revokedBy;
	private LocalDateTime revokedAt;
	private String revocationReason;

	/**
	 * Dynamic remaining lifetime in seconds.
	 */
	private Long remainingSeconds;

	/**
	 * Calculated flag indicating whether the grant has reached its expiration time.
	 */
	private Boolean isExpired;

	private LocalDateTime createTime;
	private LocalDateTime updateTime;
}
