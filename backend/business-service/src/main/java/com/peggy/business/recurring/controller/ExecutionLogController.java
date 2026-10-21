package com.peggy.business.recurring.controller;

import com.peggy.business.recurring.converter.ExecutionLogConverter;
import com.peggy.business.recurring.dto.ExecutionLogDTO;
import com.peggy.business.recurring.service.ExecutionLogService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * Read-only endpoint over {@code execution_logs} - these records are only ever
 * written by the recurring/interest scheduler, never via the API.
 */
@RestController
@RequestMapping("/api/execution-logs")
@RequiredArgsConstructor
public class ExecutionLogController {

	private final ExecutionLogService executionLogService;
	private final ExecutionLogConverter executionLogConverter;

	@GetMapping
	public BaseResponse<List<ExecutionLogDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(executionLogService.listByUserId(userId).stream()
				.map(executionLogConverter::toDto)
				.toList());
	}
}
