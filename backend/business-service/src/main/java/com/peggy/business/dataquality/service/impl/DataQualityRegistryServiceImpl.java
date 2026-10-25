package com.peggy.business.dataquality.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.dataquality.dto.DataQualityIssueDTO;
import com.peggy.business.dataquality.dto.DataQualityIssueEventDTO;
import com.peggy.business.dataquality.dto.DataQualitySummaryDTO;
import com.peggy.business.dataquality.entity.DataQualityCheckRun;
import com.peggy.business.dataquality.entity.DataQualityIssue;
import com.peggy.business.dataquality.entity.DataQualityIssueEvent;
import com.peggy.business.dataquality.mapper.DataQualityCheckRunMapper;
import com.peggy.business.dataquality.mapper.DataQualityIssueEventMapper;
import com.peggy.business.dataquality.mapper.DataQualityIssueMapper;
import com.peggy.business.dataquality.service.DataQualityRegistryService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class DataQualityRegistryServiceImpl extends ServiceImpl<DataQualityIssueMapper, DataQualityIssue>
		implements DataQualityRegistryService {

	private final DataQualityIssueEventMapper eventMapper;
	private final DataQualityCheckRunMapper checkRunMapper;

	@Override
	@Transactional(rollbackFor = Exception.class)
	public DataQualityIssue registerFinding(DataQualityFindingDTO finding) {
		if (finding == null || finding.getDeduplicationKey() == null) {
			return null;
		}

		LocalDateTime now = LocalDateTime.now();
		DataQualityIssue existing = baseMapper.selectOne(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(DataQualityIssue::getDeduplicationKey, finding.getDeduplicationKey()));

		if (existing != null) {
			// Update detection timestamp
			existing.setLastDetectedAt(now);
			existing.setDetails(finding.getDetails());
			existing.setDescription(finding.getDescription());
			existing.setTitle(finding.getTitle());
			existing.setSeverity(finding.getSeverity());

			// If previously resolved, reopen if recurrence detected
			if ("RESOLVED".equalsIgnoreCase(existing.getStatus())) {
				String prev = existing.getStatus();
				existing.setStatus("OPEN");
				existing.setResolvedAt(null);
				baseMapper.updateById(existing);
				recordEvent(existing.getId(), "SYSTEM", "REOPENED", prev, "OPEN", "Reopened due to recurring condition");
			} else {
				// If dismissed or acknowledged or open, refresh last detected
				baseMapper.updateById(existing);
			}
			return existing;
		}

		// New issue
		DataQualityIssue newIssue = DataQualityIssue.builder()
				.issueCode(finding.getIssueCode())
				.severity(finding.getSeverity() != null ? finding.getSeverity() : "MEDIUM")
				.status("OPEN")
				.scopeType(finding.getScopeType() != null ? finding.getScopeType() : "SYSTEM")
				.scopeId(finding.getScopeId())
				.userId(finding.getUserId())
				.resourceType(finding.getResourceType())
				.resourceId(finding.getResourceId())
				.deduplicationKey(finding.getDeduplicationKey())
				.title(finding.getTitle())
				.description(finding.getDescription())
				.details(finding.getDetails())
				.firstDetectedAt(now)
				.lastDetectedAt(now)
				.build();

		baseMapper.insert(newIssue);
		recordEvent(newIssue.getId(), "SYSTEM", "DETECTED", null, "OPEN", "Initial detection");
		return newIssue;
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public DataQualityIssueDTO acknowledgeIssue(Long issueId, String actorId, String note, Long requestingUserId, boolean isAdmin) {
		DataQualityIssue issue = validateAccess(issueId, requestingUserId, isAdmin);
		String prevStatus = issue.getStatus();
		issue.setStatus("ACKNOWLEDGED");
		baseMapper.updateById(issue);

		recordEvent(issue.getId(), actorId, "ACKNOWLEDGED", prevStatus, "ACKNOWLEDGED", note);
		return toDTO(issue, true);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public DataQualityIssueDTO resolveIssue(Long issueId, String actorId, String note, Long requestingUserId, boolean isAdmin) {
		DataQualityIssue issue = validateAccess(issueId, requestingUserId, isAdmin);
		String prevStatus = issue.getStatus();
		issue.setStatus("RESOLVED");
		issue.setResolvedAt(LocalDateTime.now());
		baseMapper.updateById(issue);

		recordEvent(issue.getId(), actorId, "RESOLVED", prevStatus, "RESOLVED", note);
		return toDTO(issue, true);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public DataQualityIssueDTO dismissIssue(Long issueId, String actorId, String note, Long requestingUserId, boolean isAdmin) {
		DataQualityIssue issue = validateAccess(issueId, requestingUserId, isAdmin);
		String prevStatus = issue.getStatus();
		issue.setStatus("DISMISSED");
		baseMapper.updateById(issue);

		recordEvent(issue.getId(), actorId, "DISMISSED", prevStatus, "DISMISSED", note);
		return toDTO(issue, true);
	}

	@Override
	public DataQualityIssueDTO getIssueDetail(Long issueId, Long requestingUserId, boolean isAdmin) {
		DataQualityIssue issue = validateAccess(issueId, requestingUserId, isAdmin);
		return toDTO(issue, true);
	}

	@Override
	public Page<DataQualityIssueDTO> queryIssues(
			Long userId,
			String scopeType,
			Long scopeId,
			String severity,
			String status,
			String issueCode,
			String query,
			int page,
			int size,
			boolean isAdmin) {

		Page<DataQualityIssue> issuePage = new Page<>(page, size);
		LambdaQueryWrapper<DataQualityIssue> wrapper = new LambdaQueryWrapper<>();

		if (!isAdmin) {
			if (userId == null) {
				return new Page<>(page, size);
			}
			wrapper.eq(DataQualityIssue::getUserId, userId);
		} else if (userId != null) {
			wrapper.eq(DataQualityIssue::getUserId, userId);
		}

		if (scopeType != null && !scopeType.isBlank() && !"ALL".equalsIgnoreCase(scopeType)) {
			wrapper.eq(DataQualityIssue::getScopeType, scopeType.toUpperCase());
		}
		if (scopeId != null) {
			wrapper.eq(DataQualityIssue::getScopeId, scopeId);
		}
		if (severity != null && !severity.isBlank() && !"ALL".equalsIgnoreCase(severity)) {
			wrapper.eq(DataQualityIssue::getSeverity, severity.toUpperCase());
		}
		if (status != null && !status.isBlank() && !"ALL".equalsIgnoreCase(status)) {
			wrapper.eq(DataQualityIssue::getStatus, status.toUpperCase());
		}
		if (issueCode != null && !issueCode.isBlank() && !"ALL".equalsIgnoreCase(issueCode)) {
			wrapper.eq(DataQualityIssue::getIssueCode, issueCode);
		}
		if (query != null && !query.isBlank()) {
			wrapper.and(w -> w.like(DataQualityIssue::getTitle, query)
					.or().like(DataQualityIssue::getDescription, query)
					.or().like(DataQualityIssue::getResourceId, query));
		}

		wrapper.orderByDesc(DataQualityIssue::getLastDetectedAt);
		Page<DataQualityIssue> result = baseMapper.selectPage(issuePage, wrapper);

		Page<DataQualityIssueDTO> dtoPage = new Page<>(result.getCurrent(), result.getSize(), result.getTotal());
		List<DataQualityIssueDTO> dtoList = result.getRecords().stream()
				.map(issue -> toDTO(issue, false))
				.collect(Collectors.toList());
		dtoPage.setRecords(dtoList);
		return dtoPage;
	}

	@Override
	public DataQualitySummaryDTO getSummary(Long userId, boolean isAdmin) {
		LambdaQueryWrapper<DataQualityIssue> baseWrapper = new LambdaQueryWrapper<>();
		if (!isAdmin && userId != null) {
			baseWrapper.eq(DataQualityIssue::getUserId, userId);
		} else if (userId != null) {
			baseWrapper.eq(DataQualityIssue::getUserId, userId);
		}

		long openCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED"));

		long criticalCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED")
				.eq(DataQualityIssue::getSeverity, "CRITICAL"));

		long highCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED")
				.eq(DataQualityIssue::getSeverity, "HIGH"));

		long mediumCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED")
				.eq(DataQualityIssue::getSeverity, "MEDIUM"));

		long lowCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED")
				.eq(DataQualityIssue::getSeverity, "LOW"));

		long infoCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED")
				.eq(DataQualityIssue::getSeverity, "INFO"));

		long resolvedCount = baseMapper.selectCount(new LambdaQueryWrapper<DataQualityIssue>()
				.eq(!isAdmin && userId != null, DataQualityIssue::getUserId, userId)
				.eq(DataQualityIssue::getStatus, "RESOLVED"));

		// Last check run timestamp
		LambdaQueryWrapper<DataQualityCheckRun> runWrapper = new LambdaQueryWrapper<>();
		runWrapper.orderByDesc(DataQualityCheckRun::getStartedAt).last("LIMIT 1");
		DataQualityCheckRun lastRun = checkRunMapper.selectOne(runWrapper);
		LocalDateTime lastCheckAt = lastRun != null ? lastRun.getStartedAt() : null;

		// Top recent active issues
		LambdaQueryWrapper<DataQualityIssue> topWrapper = new LambdaQueryWrapper<>();
		if (!isAdmin && userId != null) {
			topWrapper.eq(DataQualityIssue::getUserId, userId);
		}
		topWrapper.in(DataQualityIssue::getStatus, "OPEN", "ACKNOWLEDGED")
				.orderByDesc(DataQualityIssue::getLastDetectedAt)
				.last("LIMIT 5");
		List<DataQualityIssueDTO> topIssues = baseMapper.selectList(topWrapper).stream()
				.map(issue -> toDTO(issue, false))
				.collect(Collectors.toList());

		return DataQualitySummaryDTO.builder()
				.openCount(openCount)
				.criticalCount(criticalCount)
				.highCount(highCount)
				.mediumCount(mediumCount)
				.lowCount(lowCount)
				.infoCount(infoCount)
				.resolvedCount(resolvedCount)
				.lastCheckAt(lastCheckAt)
				.topIssues(topIssues)
				.build();
	}

	private DataQualityIssue validateAccess(Long issueId, Long requestingUserId, boolean isAdmin) {
		DataQualityIssue issue = baseMapper.selectById(issueId);
		if (issue == null) {
			throw new BusinessException("ISSUE_NOT_FOUND", "Data quality issue not found: " + issueId);
		}
		if (!isAdmin && issue.getUserId() != null && !issue.getUserId().equals(requestingUserId)) {
			throw new BusinessException("ACCESS_DENIED", "Access denied to data quality issue");
		}
		return issue;
	}

	private void recordEvent(Long issueId, String actorId, String action, String prev, String next, String note) {
		DataQualityIssueEvent event = DataQualityIssueEvent.builder()
				.issueId(issueId)
				.actorId(actorId != null ? actorId : "SYSTEM")
				.action(action)
				.previousStatus(prev)
				.newStatus(next)
				.note(note)
				.build();
		eventMapper.insert(event);
	}

	private DataQualityIssueDTO toDTO(DataQualityIssue issue, boolean includeEvents) {
		if (issue == null) return null;

		List<DataQualityIssueEventDTO> events = Collections.emptyList();
		if (includeEvents) {
			LambdaQueryWrapper<DataQualityIssueEvent> wrapper = new LambdaQueryWrapper<>();
			wrapper.eq(DataQualityIssueEvent::getIssueId, issue.getId())
					.orderByDesc(DataQualityIssueEvent::getCreateTime);
			events = eventMapper.selectList(wrapper).stream()
					.map(e -> DataQualityIssueEventDTO.builder()
							.id(e.getId())
							.issueId(e.getIssueId())
							.actorId(e.getActorId())
							.action(e.getAction())
							.previousStatus(e.getPreviousStatus())
							.newStatus(e.getNewStatus())
							.note(e.getNote())
							.createTime(e.getCreateTime())
							.build())
					.collect(Collectors.toList());
		}

		return DataQualityIssueDTO.builder()
				.id(issue.getId())
				.issueCode(issue.getIssueCode())
				.severity(issue.getSeverity())
				.status(issue.getStatus())
				.scopeType(issue.getScopeType())
				.scopeId(issue.getScopeId())
				.userId(issue.getUserId())
				.resourceType(issue.getResourceType())
				.resourceId(issue.getResourceId())
				.deduplicationKey(issue.getDeduplicationKey())
				.title(issue.getTitle())
				.description(issue.getDescription())
				.details(issue.getDetails())
				.firstDetectedAt(issue.getFirstDetectedAt())
				.lastDetectedAt(issue.getLastDetectedAt())
				.resolvedAt(issue.getResolvedAt())
				.createTime(issue.getCreateTime())
				.events(events)
				.build();
	}
}
