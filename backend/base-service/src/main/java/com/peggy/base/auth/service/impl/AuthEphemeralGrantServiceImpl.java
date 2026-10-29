package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.auth.converter.AuthEphemeralGrantConverter;
import com.peggy.base.auth.dto.AuthEphemeralGrantDTO;
import com.peggy.base.auth.dto.CreateEphemeralGrantRequest;
import com.peggy.base.auth.dto.EphemeralGrantsStatsDTO;
import com.peggy.base.auth.dto.RevokeEphemeralGrantRequest;
import com.peggy.base.auth.entity.AuthCapability;
import com.peggy.base.auth.entity.AuthEphemeralGrant;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import com.peggy.base.auth.mapper.AuthCapabilityMapper;
import com.peggy.base.auth.mapper.AuthEphemeralGrantMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateCapabilityMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateMapper;
import com.peggy.base.auth.service.AuthEphemeralGrantService;
import com.peggy.base.common.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class AuthEphemeralGrantServiceImpl extends ServiceImpl<AuthEphemeralGrantMapper, AuthEphemeralGrant>
		implements AuthEphemeralGrantService {

	private final AuthEphemeralGrantMapper grantMapper;
	private final AuthCapabilityMapper capabilityMapper;
	private final AuthRoleTemplateMapper roleTemplateMapper;
	private final AuthRoleTemplateCapabilityMapper roleTemplateCapabilityMapper;
	private final AuthEphemeralGrantConverter grantConverter;
	private final AuditLogService auditLogService;

	@Override
	public List<AuthEphemeralGrantDTO> listGrants(String status, String grantType, String search) {
		// Sweep expired grants first so caller gets freshest state
		reapExpiredGrants();

		LambdaQueryWrapper<AuthEphemeralGrant> query = new LambdaQueryWrapper<>();

		if (StringUtils.hasText(status) && !"ALL".equalsIgnoreCase(status)) {
			query.eq(AuthEphemeralGrant::getStatus, status.trim().toUpperCase());
		}

		if (StringUtils.hasText(grantType) && !"ALL".equalsIgnoreCase(grantType)) {
			query.eq(AuthEphemeralGrant::getGrantType, grantType.trim().toUpperCase());
		}

		if (StringUtils.hasText(search)) {
			String kw = search.trim().toLowerCase();
			query.and(q -> q.like(AuthEphemeralGrant::getGranteeUsername, kw)
					.or().like(AuthEphemeralGrant::getCapabilityCode, kw)
					.or().like(AuthEphemeralGrant::getRoleName, kw)
					.or().like(AuthEphemeralGrant::getJustification, kw));
		}

		query.orderByDesc(AuthEphemeralGrant::getCreateTime);

		List<AuthEphemeralGrant> list = grantMapper.selectList(query);
		return list.stream().map(this::enrichDto).toList();
	}

	@Override
	public AuthEphemeralGrantDTO getGrantById(Long id) {
		AuthEphemeralGrant grant = grantMapper.selectById(id);
		if (grant == null) {
			throw new BusinessException("GRANT_NOT_FOUND", "Ephemeral grant not found: " + id);
		}
		return enrichDto(grant);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public AuthEphemeralGrantDTO createGrant(CreateEphemeralGrantRequest request) {
		String grantType = request.getGrantType().trim().toUpperCase();
		if (!"CAPABILITY".equals(grantType) && !"ROLE_DELEGATION".equals(grantType)) {
			throw new BusinessException("INVALID_GRANT_TYPE", "grantType must be 'CAPABILITY' or 'ROLE_DELEGATION'");
		}

		if (!StringUtils.hasText(request.getGranteeUsername())) {
			throw new BusinessException("MISSING_GRANTEE", "granteeUsername is mandatory");
		}

		if (request.getTtlSeconds() == null || request.getTtlSeconds() <= 0) {
			throw new BusinessException("INVALID_TTL", "ttlSeconds must be greater than 0");
		}

		if (!StringUtils.hasText(request.getJustification())) {
			throw new BusinessException("MISSING_JUSTIFICATION", "Mandatory business justification required for ephemeral elevation");
		}

		AuthEphemeralGrant entity = new AuthEphemeralGrant();
		entity.setGrantType(grantType);
		entity.setGranteeUsername(request.getGranteeUsername().trim());
		entity.setTtlSeconds(request.getTtlSeconds());
		entity.setJustification(request.getJustification().trim());
		entity.setGrantedBy(StringUtils.hasText(request.getGrantedBy()) ? request.getGrantedBy().trim() : "admin");
		entity.setStatus("ACTIVE");

		LocalDateTime now = LocalDateTime.now();
		entity.setStartsAt(now);
		entity.setExpiresAt(now.plusSeconds(request.getTtlSeconds()));

		if ("CAPABILITY".equals(grantType)) {
			AuthCapability cap = null;
			if (request.getCapabilityId() != null) {
				cap = capabilityMapper.selectById(request.getCapabilityId());
			} else if (StringUtils.hasText(request.getCapabilityCode())) {
				cap = capabilityMapper.selectOne(new LambdaQueryWrapper<AuthCapability>()
						.eq(AuthCapability::getCode, request.getCapabilityCode().trim()));
			}

			if (cap == null) {
				throw new BusinessException("CAPABILITY_NOT_FOUND", "Target capability not found in catalog");
			}

			entity.setCapabilityId(cap.getId());
			entity.setCapabilityCode(cap.getCode());
		} else {
			AuthRoleTemplate role = null;
			if (request.getRoleTemplateId() != null) {
				role = roleTemplateMapper.selectById(request.getRoleTemplateId());
			} else if (StringUtils.hasText(request.getRoleName())) {
				role = roleTemplateMapper.selectOne(new LambdaQueryWrapper<AuthRoleTemplate>()
						.eq(AuthRoleTemplate::getName, request.getRoleName().trim().toUpperCase()));
			}

			if (role == null) {
				throw new BusinessException("ROLE_NOT_FOUND", "Target role template not found in governance registry");
			}

			entity.setRoleTemplateId(role.getId());
			entity.setRoleName(role.getName());
		}

		grantMapper.insert(entity);

		String targetDesc = "CAPABILITY".equals(grantType)
				? "capability " + entity.getCapabilityCode()
				: "role " + entity.getRoleName();

		auditLogService.record(
				0L,
				"ADMIN",
				"EPHEMERAL_GRANT_CREATED",
				"AUTH_EPHEMERAL_GRANT",
				entity.getId(),
				"Elevated " + entity.getGranteeUsername() + " with " + targetDesc + " (TTL: " + entity.getTtlSeconds()
						+ "s, Expires: " + entity.getExpiresAt() + ") Reason: " + entity.getJustification(),
				"127.0.0.1"
		);

		return enrichDto(entity);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public AuthEphemeralGrantDTO revokeGrant(Long id, RevokeEphemeralGrantRequest request) {
		AuthEphemeralGrant grant = getById(id);
		if (grant == null) {
			throw new BusinessException("GRANT_NOT_FOUND", "Ephemeral grant not found: " + id);
		}

		if (!"ACTIVE".equalsIgnoreCase(grant.getStatus())) {
			throw new BusinessException("ALREADY_INACTIVE", "Grant is already " + grant.getStatus());
		}

		grant.setStatus("REVOKED");
		grant.setRevokedAt(LocalDateTime.now());
		grant.setRevokedBy(StringUtils.hasText(request.getRevokedBy()) ? request.getRevokedBy().trim() : "admin");
		grant.setRevocationReason(StringUtils.hasText(request.getRevocationReason())
				? request.getRevocationReason().trim()
				: "Early administrative revocation");

		grantMapper.updateById(grant);

		auditLogService.record(
				0L,
				"ADMIN",
				"EPHEMERAL_GRANT_REVOKED",
				"AUTH_EPHEMERAL_GRANT",
				grant.getId(),
				"Early revocation of grant " + grant.getId() + " for " + grant.getGranteeUsername()
						+ " by " + grant.getRevokedBy() + ". Reason: " + grant.getRevocationReason(),
				"127.0.0.1"
		);

		return enrichDto(grant);
	}

	@Override
	public EphemeralGrantsStatsDTO getStats() {
		reapExpiredGrants();

		List<AuthEphemeralGrant> all = grantMapper.selectList(null);
		LocalDateTime now = LocalDateTime.now();

		long active = 0;
		long expiringSoon = 0;
		long expired = 0;
		long revoked = 0;
		long capCount = 0;
		long roleCount = 0;

		for (AuthEphemeralGrant g : all) {
			String status = g.getStatus() != null ? g.getStatus().toUpperCase() : "ACTIVE";
			if ("ACTIVE".equals(status)) {
				active++;
				long remaining = Math.max(0, Duration.between(now, g.getExpiresAt()).getSeconds());
				if (remaining > 0 && remaining <= 1800) {
					expiringSoon++;
				}
			} else if ("EXPIRED".equals(status)) {
				expired++;
			} else if ("REVOKED".equals(status)) {
				revoked++;
			}

			if ("CAPABILITY".equalsIgnoreCase(g.getGrantType())) {
				capCount++;
			} else if ("ROLE_DELEGATION".equalsIgnoreCase(g.getGrantType())) {
				roleCount++;
			}
		}

		return EphemeralGrantsStatsDTO.builder()
				.totalCount(all.size())
				.activeCount(active)
				.expiringSoonCount(expiringSoon)
				.expiredCount(expired)
				.revokedCount(revoked)
				.capabilityGrantsCount(capCount)
				.roleDelegationsCount(roleCount)
				.build();
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	@Scheduled(fixedRate = 60000)
	public int reapExpiredGrants() {
		LocalDateTime now = LocalDateTime.now();
		LambdaQueryWrapper<AuthEphemeralGrant> query = new LambdaQueryWrapper<>();
		query.eq(AuthEphemeralGrant::getStatus, "ACTIVE")
				.le(AuthEphemeralGrant::getExpiresAt, now);
		List<AuthEphemeralGrant> overdue = grantMapper.selectList(query);

		if (overdue.isEmpty()) {
			return 0;
		}

		for (AuthEphemeralGrant g : overdue) {
			g.setStatus("EXPIRED");
			grantMapper.updateById(g);

			auditLogService.record(
					0L,
					"SYSTEM",
					"EPHEMERAL_GRANT_EXPIRED",
					"AUTH_EPHEMERAL_GRANT",
					g.getId(),
					"TTL elapsed for " + g.getGranteeUsername() + " on "
							+ ("CAPABILITY".equalsIgnoreCase(g.getGrantType()) ? g.getCapabilityCode() : g.getRoleName()),
					"127.0.0.1"
			);
		}

		log.info("Reaped {} expired ephemeral privilege grants", overdue.size());
		return overdue.size();
	}

	@Override
	public List<AuthEphemeralGrant> getActiveGrantsForGrantee(String username) {
		if (!StringUtils.hasText(username)) {
			return List.of();
		}
		LocalDateTime now = LocalDateTime.now();
		LambdaQueryWrapper<AuthEphemeralGrant> query = new LambdaQueryWrapper<>();
		query.eq(AuthEphemeralGrant::getGranteeUsername, username.trim())
				.eq(AuthEphemeralGrant::getStatus, "ACTIVE")
				.gt(AuthEphemeralGrant::getExpiresAt, now);
		return grantMapper.selectList(query);
	}

	@Override
	public boolean hasActiveEphemeralCapability(String username, String capabilityCode) {
		if (!StringUtils.hasText(username) || !StringUtils.hasText(capabilityCode)) {
			return false;
		}

		List<AuthEphemeralGrant> active = getActiveGrantsForGrantee(username);
		String targetCode = capabilityCode.trim().toLowerCase();

		for (AuthEphemeralGrant g : active) {
			// Direct capability match
			if ("CAPABILITY".equalsIgnoreCase(g.getGrantType())) {
				if (g.getCapabilityCode() != null && targetCode.equalsIgnoreCase(g.getCapabilityCode().trim())) {
					return true;
				}
			}
			// Delegated role template match
			else if ("ROLE_DELEGATION".equalsIgnoreCase(g.getGrantType()) && g.getRoleTemplateId() != null) {
				List<AuthRoleTemplateCapability> roleCaps = roleTemplateCapabilityMapper.selectList(
						new LambdaQueryWrapper<AuthRoleTemplateCapability>()
								.eq(AuthRoleTemplateCapability::getRoleTemplateId, g.getRoleTemplateId()));
				for (AuthRoleTemplateCapability rc : roleCaps) {
					AuthCapability cap = capabilityMapper.selectById(rc.getCapabilityId());
					if (cap != null && targetCode.equalsIgnoreCase(cap.getCode())) {
						return true;
					}
				}
			}
		}

		return false;
	}

	private AuthEphemeralGrantDTO enrichDto(AuthEphemeralGrant entity) {
		AuthEphemeralGrantDTO dto = grantConverter.toDto(entity);
		LocalDateTime now = LocalDateTime.now();
		boolean expired = now.isAfter(entity.getExpiresAt());
		dto.setIsExpired(expired);

		if ("ACTIVE".equalsIgnoreCase(entity.getStatus()) && !expired) {
			long rem = Duration.between(now, entity.getExpiresAt()).getSeconds();
			dto.setRemainingSeconds(Math.max(0, rem));
		} else {
			dto.setRemainingSeconds(0L);
		}
		return dto;
	}
}
