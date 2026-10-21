package com.peggy.base.auth.service;

import com.peggy.base.auth.dto.RegisterRequest;
import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;

/**
 * Orchestrates credential verification and JWT issuance for both admin-panel
 * and mobile-app (regular user) logins.
 */
public interface AuthenticationService {

	/**
	 * Authenticates an admin-panel operator against the {@code admins} table.
	 *
	 * @throws com.peggy.base.common.exception.BusinessException if credentials are invalid
	 */
	AuthResponse adminLogin(AuthRequest request);

	/**
	 * Authenticates a mobile-app user against the {@code auth_account} table.
	 *
	 * @throws com.peggy.base.common.exception.BusinessException if credentials are invalid
	 */
	AuthResponse userLogin(AuthRequest request);

	/**
	 * Creates a new {@code User} profile plus its linked {@code Auth} login
	 * credentials, then issues a token (auto-login).
	 *
	 * @throws com.peggy.base.common.exception.BusinessException if the username is already taken
	 */
	AuthResponse register(RegisterRequest request);
}
