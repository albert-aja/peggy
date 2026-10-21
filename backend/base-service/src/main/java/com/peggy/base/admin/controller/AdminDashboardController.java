package com.peggy.base.admin.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.audit.entity.AuditLog;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.user.entity.User;
import com.peggy.base.user.service.UserService;
import com.peggy.shared.dto.BaseResponse;
import lombok.Builder;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping({"/api/v1/admin/dashboard", "/api/admin/dashboard"})
@RequiredArgsConstructor
public class AdminDashboardController {

	private final UserService userService;
	private final AuditLogService auditLogService;

	@GetMapping
	public BaseResponse<DashboardStats> getStats() {
		long totalUsers = userService.count();
		long activeUsers = userService.count(new LambdaQueryWrapper<User>().isNotNull(User::getLastLoginAt));
		List<AuditLog> recentLogs = auditLogService.list(
				new LambdaQueryWrapper<AuditLog>().orderByDesc(AuditLog::getId).last("LIMIT 5")
		);

		DashboardStats stats = DashboardStats.builder()
				.totalUsers(totalUsers)
				.activeUsers(activeUsers)
				.systemStatus("HEALTHY")
				.appVersion("1.0.0")
				.recentAuditLogs(recentLogs)
				.build();

		return BaseResponse.ok(stats);
	}

	@Data
	@Builder
	public static class DashboardStats {
		private long totalUsers;
		private long activeUsers;
		private String systemStatus;
		private String appVersion;
		private List<AuditLog> recentAuditLogs;
	}
}
