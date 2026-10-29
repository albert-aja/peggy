package com.peggy.base.auth.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.auth.dto.AuthEphemeralGrantDTO;
import com.peggy.base.auth.dto.CreateEphemeralGrantRequest;
import com.peggy.base.auth.dto.EphemeralGrantsStatsDTO;
import com.peggy.base.auth.dto.RevokeEphemeralGrantRequest;
import com.peggy.base.auth.entity.AuthEphemeralGrant;

import java.util.List;

/**
 * Service contract for managing Temporal Role Delegation & Ephemeral Grants.
 */
public interface AuthEphemeralGrantService extends IService<AuthEphemeralGrant> {

	/**
	 * Lists ephemeral grants filtered by status, grantType, and search keyword.
	 */
	List<AuthEphemeralGrantDTO> listGrants(String status, String grantType, String search);

	/**
	 * Retrieves an ephemeral grant by ID.
	 */
	AuthEphemeralGrantDTO getGrantById(Long id);

	/**
	 * Creates a new ephemeral privilege elevation grant or temporal role delegation.
	 */
	AuthEphemeralGrantDTO createGrant(CreateEphemeralGrantRequest request);

	/**
	 * Manually revokes an active ephemeral grant prior to its TTL expiration.
	 */
	AuthEphemeralGrantDTO revokeGrant(Long id, RevokeEphemeralGrantRequest request);

	/**
	 * Fetches aggregated metrics and status distribution for ephemeral grants.
	 */
	EphemeralGrantsStatsDTO getStats();

	/**
	 * Evaluates and reaps all active grants whose expiration timestamp has elapsed.
	 *
	 * @return number of grants transitioned to EXPIRED
	 */
	int reapExpiredGrants();

	/**
	 * Retrieves all currently active grants for an operator username.
	 */
	List<AuthEphemeralGrant> getActiveGrantsForGrantee(String username);

	/**
	 * Checks if an operator holds an active, non-expired ephemeral grant for the given capability code.
	 */
	boolean hasActiveEphemeralCapability(String username, String capabilityCode);
}
