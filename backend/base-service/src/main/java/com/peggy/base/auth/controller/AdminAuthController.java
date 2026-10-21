package com.peggy.base.auth.controller;

import com.peggy.base.auth.service.AuthenticationService;
import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Admin-panel authentication endpoints, backed by the {@code admins} table.
 */
@RestController
@RequestMapping("/api/auth/admin")
@RequiredArgsConstructor
public class AdminAuthController {

	private final AuthenticationService authenticationService;

	@PostMapping("/login")
	public BaseResponse<AuthResponse> login(@RequestBody AuthRequest request) {
		return BaseResponse.ok(authenticationService.adminLogin(request));
	}

	@PostMapping("/logout")
	public BaseResponse<Void> logout() {
		return BaseResponse.ok(null);
	}
}
