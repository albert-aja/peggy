package com.peggy.business.dataquality.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.dataquality.checker.DataQualityChecker;
import com.peggy.business.dataquality.checker.ExternalDataFreshnessChecker;
import com.peggy.business.dataquality.dto.DataQualityCheckRunDTO;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.dataquality.dto.ExternalDataHealthDTO;
import com.peggy.business.dataquality.entity.DataQualityCheckRun;
import com.peggy.business.dataquality.mapper.DataQualityCheckRunMapper;
import com.peggy.business.dataquality.service.DataQualityEngineService;
import com.peggy.business.dataquality.service.DataQualityRegistryService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class DataQualityEngineServiceImpl implements DataQualityEngineService {

	private final List<DataQualityChecker> checkers;
	private final DataQualityRegistryService registryService;
	private final DataQualityCheckRunMapper checkRunMapper;
	private final ExternalDataFreshnessChecker externalDataFreshnessChecker;

	@Override
	public DataQualityCheckRunDTO executeCheck(String checkCode, String scopeType, Long scopeId, Long userId, String triggeredBy) {
		String targetCode = (checkCode == null || checkCode.isBlank()) ? "ALL" : checkCode.trim().toUpperCase();
		String targetScope = (scopeType == null || scopeType.isBlank()) ? (userId != null ? "USER" : "SYSTEM") : scopeType.trim().toUpperCase();

		LocalDateTime start = LocalDateTime.now();
		DataQualityCheckRun run = DataQualityCheckRun.builder()
				.checkCode(targetCode)
				.scopeType(targetScope)
				.scopeId(scopeId)
				.status("RUNNING")
				.startedAt(start)
				.findingsCount(0)
				.triggeredBy(triggeredBy != null ? triggeredBy : "SYSTEM")
				.build();
		checkRunMapper.insert(run);

		int totalFindings = 0;
		StringBuilder errorSummary = new StringBuilder();

		try {
			List<DataQualityChecker> activeCheckers = findCheckers(targetCode);
			if (activeCheckers.isEmpty()) {
				throw new BusinessException("UNKNOWN_CHECKER", "No quality checker found matching code: " + targetCode);
			}

			for (DataQualityChecker checker : activeCheckers) {
				try {
					List<DataQualityFindingDTO> findings = checker.runCheck(targetScope, scopeId, userId);
					if (findings != null) {
						for (DataQualityFindingDTO finding : findings) {
							registryService.registerFinding(finding);
							totalFindings++;
						}
					}
				} catch (Exception ex) {
					log.error("Checker {} failed during execution: {}", checker.getCheckCode(), ex.getMessage(), ex);
					if (!errorSummary.isEmpty()) {
						errorSummary.append("; ");
					}
					errorSummary.append(checker.getCheckCode()).append(": ").append(ex.getMessage());
				}
			}

			LocalDateTime finished = LocalDateTime.now();
			run.setFinishedAt(finished);
			run.setFindingsCount(totalFindings);
			if (!errorSummary.isEmpty()) {
				run.setStatus("FAILED");
				run.setErrorSummary(errorSummary.toString());
			} else {
				run.setStatus("SUCCESS");
			}
			checkRunMapper.updateById(run);

		} catch (Exception e) {
			log.error("Quality check run {} failed: {}", run.getId(), e.getMessage(), e);
			run.setFinishedAt(LocalDateTime.now());
			run.setStatus("FAILED");
			run.setErrorSummary(e.getMessage());
			checkRunMapper.updateById(run);
		}

		return toDTO(run);
	}

	@Override
	public Page<DataQualityCheckRunDTO> queryCheckRuns(String checkCode, String status, int page, int size) {
		Page<DataQualityCheckRun> runPage = new Page<>(page, size);
		LambdaQueryWrapper<DataQualityCheckRun> wrapper = new LambdaQueryWrapper<>();

		if (checkCode != null && !checkCode.isBlank() && !"ALL".equalsIgnoreCase(checkCode)) {
			wrapper.eq(DataQualityCheckRun::getCheckCode, checkCode.toUpperCase());
		}
		if (status != null && !status.isBlank() && !"ALL".equalsIgnoreCase(status)) {
			wrapper.eq(DataQualityCheckRun::getStatus, status.toUpperCase());
		}

		wrapper.orderByDesc(DataQualityCheckRun::getStartedAt);
		Page<DataQualityCheckRun> result = checkRunMapper.selectPage(runPage, wrapper);

		Page<DataQualityCheckRunDTO> dtoPage = new Page<>(result.getCurrent(), result.getSize(), result.getTotal());
		List<DataQualityCheckRunDTO> dtoList = result.getRecords().stream()
				.map(this::toDTO)
				.collect(Collectors.toList());
		dtoPage.setRecords(dtoList);
		return dtoPage;
	}

	@Override
	public DataQualityCheckRunDTO getCheckRun(Long runId) {
		DataQualityCheckRun run = checkRunMapper.selectById(runId);
		if (run == null) {
			throw new BusinessException("RUN_NOT_FOUND", "Check run record not found: " + runId);
		}
		return toDTO(run);
	}

	@Override
	public List<ExternalDataHealthDTO> getExternalDataHealth() {
		return externalDataFreshnessChecker.checkAllHealth();
	}

	/**
	 * Periodic background execution (every 6 hours) of comprehensive system quality checks.
	 */
	@Scheduled(cron = "${peggy.data-quality.cron:0 0 */6 * * ?}")
	public void scheduledSystemQualityAudit() {
		log.info("Starting scheduled periodic financial data quality audit...");
		try {
			DataQualityCheckRunDTO run = executeCheck("ALL", "SYSTEM", null, null, "CRON_SCHEDULER");
			log.info("Scheduled data quality audit completed: status={}, findings={}", run.getStatus(), run.getFindingsCount());
		} catch (Exception e) {
			log.error("Scheduled data quality audit encountered error: {}", e.getMessage(), e);
		}
	}

	private List<DataQualityChecker> findCheckers(String code) {
		if ("ALL".equalsIgnoreCase(code)) {
			return checkers;
		}
		List<DataQualityChecker> matched = new ArrayList<>();
		for (DataQualityChecker c : checkers) {
			if (c.getCheckCode().equalsIgnoreCase(code)) {
				matched.add(c);
			}
		}
		return matched;
	}

	private DataQualityCheckRunDTO toDTO(DataQualityCheckRun run) {
		if (run == null) return null;

		Long durationMs = null;
		if (run.getStartedAt() != null && run.getFinishedAt() != null) {
			durationMs = Duration.between(run.getStartedAt(), run.getFinishedAt()).toMillis();
		}

		return DataQualityCheckRunDTO.builder()
				.id(run.getId())
				.checkCode(run.getCheckCode())
				.scopeType(run.getScopeType())
				.scopeId(run.getScopeId())
				.status(run.getStatus())
				.startedAt(run.getStartedAt())
				.finishedAt(run.getFinishedAt())
				.findingsCount(run.getFindingsCount())
				.errorSummary(run.getErrorSummary())
				.triggeredBy(run.getTriggeredBy())
				.durationMs(durationMs)
				.build();
	}
}
