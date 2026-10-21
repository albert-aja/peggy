package com.peggy.base.audit.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.base.audit.entity.AuditLog;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping({"/api/v1/admin/audit-logs", "/api/admin/audit-logs"})
@RequiredArgsConstructor
public class AuditLogController {

	private final AuditLogService auditLogService;

	@GetMapping
	public BaseResponse<Page<AuditLog>> list(
			@RequestParam(defaultValue = "1") long page,
			@RequestParam(defaultValue = "20") long size,
			@RequestParam(required = false) String action,
			@RequestParam(required = false) String entityType) {

		Page<AuditLog> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<AuditLog> query = new LambdaQueryWrapper<>();
		if (action != null && !action.isBlank()) {
			query.eq(AuditLog::getAction, action);
		}
		if (entityType != null && !entityType.isBlank()) {
			query.eq(AuditLog::getEntityType, entityType);
		}
		query.orderByDesc(AuditLog::getId);
		return BaseResponse.ok(auditLogService.page(pageParam, query));
	}

	@GetMapping("/{id}")
	public BaseResponse<AuditLog> getById(@PathVariable Long id) {
		return BaseResponse.ok(auditLogService.getById(id));
	}
}
