package com.peggy.base.auth.controller;

import com.peggy.base.auth.dto.RegisterRequest;
import com.peggy.base.auth.service.AuthenticationService;
import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Mobile-app (regular user) authentication endpoints.
 */
@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

	private final AuthenticationService authenticationService;

	@PostMapping("/register")
	public BaseResponse<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
		return BaseResponse.ok(authenticationService.register(request));
	}

	@PostMapping("/login")
	public BaseResponse<AuthResponse> login(@RequestBody AuthRequest request) {
		return BaseResponse.ok(authenticationService.userLogin(request));
	}

	@PostMapping("/logout")
	public BaseResponse<Void> logout() {
		return BaseResponse.ok(null);
	}
}
