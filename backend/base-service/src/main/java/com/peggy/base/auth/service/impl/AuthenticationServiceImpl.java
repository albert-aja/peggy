package com.peggy.base.auth.service.impl;

import com.peggy.base.auth.dto.RegisterRequest;
import com.peggy.base.auth.entity.Admin;
import com.peggy.base.auth.entity.Auth;
import com.peggy.base.auth.service.AdminService;
import com.peggy.base.auth.service.AuthService;
import com.peggy.base.auth.service.AuthenticationService;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.common.util.JwtUtil;
import com.peggy.base.user.entity.User;
import com.peggy.base.user.service.UserService;
import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;

/**
 * Default implementation of {@link AuthenticationService}.
 */
@Service
@RequiredArgsConstructor
public class AuthenticationServiceImpl implements AuthenticationService {

	private static final String INVALID_CREDENTIALS = "Invalid username or password";

	private final AdminService adminService;
	private final AuthService authService;
	private final UserService userService;
	private final PasswordEncoder passwordEncoder;
	private final JwtUtil jwtUtil;

	@Override
	public AuthResponse adminLogin(AuthRequest request) {
		Admin admin = adminService.getActiveByUsername(request.getUsername());
		if (admin == null || !passwordEncoder.matches(request.getPassword(), admin.getPasswordHash())) {
			throw new BusinessException("AUTH_INVALID_CREDENTIALS", INVALID_CREDENTIALS);
		}

		String token = jwtUtil.generateToken(
				String.valueOf(admin.getId()),
				Map.of("role", admin.getRole(), "type", "admin"));

		return new AuthResponse(token, admin.getId(), admin.getRole());
	}

	@Override
	public AuthResponse userLogin(AuthRequest request) {
		Auth auth = authService.getByUsername(request.getUsername());
		if (auth == null || !passwordEncoder.matches(request.getPassword(), auth.getPasswordHash())) {
			throw new BusinessException("AUTH_INVALID_CREDENTIALS", INVALID_CREDENTIALS);
		}

		userService.touchLastLogin(auth.getUserId());

		String token = jwtUtil.generateToken(
				String.valueOf(auth.getUserId()),
				Map.of("type", "user"));

		return new AuthResponse(token, auth.getUserId());
	}

	@Override
	@Transactional
	public AuthResponse register(RegisterRequest request) {
		if (authService.getByUsername(request.getUsername()) != null) {
			throw new BusinessException("AUTH_USERNAME_TAKEN", "Username already taken: " + request.getUsername());
		}

		User user = userService.createWithEmail(request.getEmail());

		Auth auth = new Auth();
		auth.setUserId(user.getId());
		auth.setUsername(request.getUsername());
		auth.setPasswordHash(passwordEncoder.encode(request.getPassword()));
		authService.save(auth);

		String token = jwtUtil.generateToken(String.valueOf(user.getId()), Map.of("type", "user"));
		return new AuthResponse(token, user.getId());
	}
}
