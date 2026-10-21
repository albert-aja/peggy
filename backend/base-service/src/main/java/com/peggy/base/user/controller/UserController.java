package com.peggy.base.user.controller;

import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.user.converter.UserConverter;
import com.peggy.base.user.dto.UserDTO;
import com.peggy.base.user.entity.User;
import com.peggy.base.user.service.UserService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * User profile endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 */
@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UserController {

	private final UserService userService;
	private final UserConverter userConverter;

	@GetMapping("/me")
	public BaseResponse<UserDTO> getSelf(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(userConverter.toDto(require(userId)));
	}

	@GetMapping("/{id}")
	public BaseResponse<UserDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(userConverter.toDto(require(id)));
	}

	@PutMapping("/me")
	public BaseResponse<UserDTO> updateSelf(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody UserDTO dto) {
		User user = require(userId);
		user.setEmail(dto.getEmail());
		if (dto.getBiometricEnabled() != null) {
			user.setBiometricEnabled(dto.getBiometricEnabled());
		}
		userService.updateById(user);
		return BaseResponse.ok(userConverter.toDto(user));
	}

	@PutMapping("/me/pin")
	public BaseResponse<Void> updatePin(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody PinRequest request) {
		require(userId);
		userService.updatePin(userId, request.getPin());
		return BaseResponse.ok(null);
	}

	private User require(Long id) {
		User user = userService.getById(id);
		if (user == null) {
			throw new BusinessException("USER_NOT_FOUND", "User not found: " + id);
		}
		return user;
	}

	@Data
	public static class PinRequest {

		@NotBlank
		private String pin;
	}
}

