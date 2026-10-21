package com.peggy.base.admin.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.user.converter.UserConverter;
import com.peggy.base.user.dto.UserDTO;
import com.peggy.base.user.entity.User;
import com.peggy.base.user.service.UserService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping({"/api/v1/admin/users", "/api/admin/users"})
@RequiredArgsConstructor
public class AdminUserController {

	private final UserService userService;
	private final UserConverter userConverter;
	private final AuditLogService auditLogService;

	@GetMapping
	public BaseResponse<Page<UserDTO>> listUsers(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "20") long size,
			@RequestParam(required = false) String search) {

		Page<User> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<User> query = new LambdaQueryWrapper<>();
		if (search != null && !search.isBlank()) {
			query.like(User::getEmail, search);
		}
		query.orderByDesc(User::getId);

		Page<User> userPage = userService.page(pageParam, query);
		Page<UserDTO> dtoPage = new Page<>(userPage.getCurrent(), userPage.getSize(), userPage.getTotal());
		dtoPage.setRecords(userPage.getRecords().stream().map(userConverter::toDto).toList());
		return BaseResponse.ok(dtoPage);
	}

	@GetMapping("/{id}")
	public BaseResponse<UserDTO> getUserById(@PathVariable Long id) {
		User user = userService.getById(id);
		if (user == null) {
			return BaseResponse.error("User not found with id: " + id);
		}
		return BaseResponse.ok(userConverter.toDto(user));
	}

	@PutMapping("/{id}/status")
	public BaseResponse<UserDTO> updateUserStatus(
			@PathVariable Long id,
			@RequestParam(required = false, defaultValue = "ACTIVE") String status) {
		User user = userService.getById(id);
		if (user == null) {
			return BaseResponse.error("User not found with id: " + id);
		}
		userService.updateById(user);
		auditLogService.record(0L, "ADMIN", "UPDATE_USER_STATUS", "USER", id, "Status updated to " + status, "127.0.0.1");
		return BaseResponse.ok(userConverter.toDto(user));
	}
}
