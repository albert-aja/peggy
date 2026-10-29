package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.auth.converter.AuthCapabilityConverter;
import com.peggy.base.auth.converter.AuthRoleTemplateCapabilityConverter;
import com.peggy.base.auth.converter.AuthRoleTemplateConverter;
import com.peggy.base.auth.dto.*;
import com.peggy.base.auth.entity.AuthCapability;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import com.peggy.base.auth.service.AuthCapabilityService;
import com.peggy.base.auth.service.AuthRoleTemplateCapabilityService;
import com.peggy.base.auth.service.AuthRoleTemplateService;
import com.peggy.base.auth.service.RbacMatrixService;
import com.peggy.base.common.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.stream.Collectors;

/**
 * Enterprise service managing the Granular RBAC Permissions Matrix.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RbacMatrixServiceImpl implements RbacMatrixService {

	private final AuthRoleTemplateService roleTemplateService;
	private final AuthCapabilityService capabilityService;
	private final AuthRoleTemplateCapabilityService grantService;
	private final AuthRoleTemplateConverter roleConverter;
	private final AuthCapabilityConverter capabilityConverter;
	private final AuthRoleTemplateCapabilityConverter grantConverter;
	private final AuditLogService auditLogService;
	private final com.peggy.base.auth.mapper.AuthEphemeralGrantMapper ephemeralGrantMapper;
	private final com.peggy.base.auth.converter.AuthEphemeralGrantConverter ephemeralGrantConverter;

	@Override
	public RbacMatrixDTO getMatrix() {
		List<AuthRoleTemplate> roles = roleTemplateService.list();
		List<AuthCapability> capabilities = capabilityService.list();

		// Auto seed defaults on first view if tables are empty
		if (roles.isEmpty() || capabilities.isEmpty()) {
			seedDefaultsIfEmpty();
			roles = roleTemplateService.list();
			capabilities = capabilityService.list();
		}

		List<AuthRoleTemplateCapability> grants = grantService.list();

		Map<Long, Set<Long>> grantsByRoleId = new HashMap<>();
		for (AuthRoleTemplate role : roles) {
			grantsByRoleId.put(role.getId(), new HashSet<>());
		}

		for (AuthRoleTemplateCapability grant : grants) {
			grantsByRoleId.computeIfAbsent(grant.getRoleTemplateId(), k -> new HashSet<>())
					.add(grant.getCapabilityId());
		}

		List<AuthRoleTemplateDTO> roleDtos = roles.stream()
				.map(roleConverter::toDto)
				.sorted(Comparator.comparing(AuthRoleTemplateDTO::getName))
				.toList();

		List<AuthCapabilityDTO> capDtos = capabilities.stream()
				.map(capabilityConverter::toDto)
				.sorted(Comparator.comparing(AuthCapabilityDTO::getResource)
						.thenComparing(AuthCapabilityDTO::getAction))
				.toList();

		List<AuthRoleTemplateCapabilityDTO> grantDtos = grants.stream()
				.map(grantConverter::toDto)
				.toList();

		long uniqueResources = capabilities.stream()
				.map(AuthCapability::getResource)
				.filter(Objects::nonNull)
				.distinct()
				.count();

		int totalPossibleGrants = roles.size() * capabilities.size();
		double leastPrivilege = totalPossibleGrants > 0
				? Math.round((1.0 - ((double) grants.size() / totalPossibleGrants)) * 1000.0) / 10.0
				: 100.0;

		double avgGrants = roles.isEmpty() ? 0.0 : Math.round(((double) grants.size() / roles.size()) * 10.0) / 10.0;

		RbacStatsDTO stats = RbacStatsDTO.builder()
				.totalRoles(roles.size())
				.totalCapabilities(capabilities.size())
				.totalGrants(grants.size())
				.totalResources((int) uniqueResources)
				.averageGrantsPerRole(avgGrants)
				.leastPrivilegeIndex(leastPrivilege)
				.build();

		return RbacMatrixDTO.builder()
				.roles(roleDtos)
				.capabilities(capDtos)
				.grantsByRoleId(grantsByRoleId)
				.rawGrants(grantDtos)
				.stats(stats)
				.build();
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Map<String, Object> toggleGrant(RbacToggleRequest request) {
		AuthRoleTemplate role = requireRole(request.getRoleTemplateId());
		AuthCapability cap = requireCapability(request.getCapabilityId());

		LambdaQueryWrapper<AuthRoleTemplateCapability> query = new LambdaQueryWrapper<AuthRoleTemplateCapability>()
				.eq(AuthRoleTemplateCapability::getRoleTemplateId, role.getId())
				.eq(AuthRoleTemplateCapability::getCapabilityId, cap.getId());

		AuthRoleTemplateCapability existing = grantService.getOne(query, false);
		boolean nowGranted;

		if (request.getGranted() != null) {
			if (request.getGranted()) {
				if (existing == null) {
					AuthRoleTemplateCapability newGrant = new AuthRoleTemplateCapability();
					newGrant.setRoleTemplateId(role.getId());
					newGrant.setCapabilityId(cap.getId());
					grantService.save(newGrant);
				}
				nowGranted = true;
			} else {
				if (existing != null) {
					grantService.removeById(existing.getId());
				}
				nowGranted = false;
			}
		} else {
			if (existing != null) {
				grantService.removeById(existing.getId());
				nowGranted = false;
			} else {
				AuthRoleTemplateCapability newGrant = new AuthRoleTemplateCapability();
				newGrant.setRoleTemplateId(role.getId());
				newGrant.setCapabilityId(cap.getId());
				grantService.save(newGrant);
				nowGranted = true;
			}
		}

		auditLogService.record(
				0L,
				"ADMIN",
				nowGranted ? "RBAC_GRANT" : "RBAC_REVOKE",
				"AUTH_ROLE_TEMPLATE",
				role.getId(),
				(nowGranted ? "Granted " : "Revoked ") + cap.getCode() + " for role " + role.getName(),
				"127.0.0.1"
		);

		return Map.of(
				"roleTemplateId", role.getId(),
				"roleName", role.getName(),
				"capabilityId", cap.getId(),
				"capabilityCode", cap.getCode(),
				"granted", nowGranted,
				"message", (nowGranted ? "Granted " : "Revoked ") + cap.getCode() + " successfully"
		);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Map<String, Object> bulkAssign(RbacBulkAssignRequest request) {
		AuthRoleTemplate role = requireRole(request.getRoleTemplateId());
		String action = request.getAction().toUpperCase();

		List<AuthCapability> allCaps = capabilityService.list();
		List<AuthRoleTemplateCapability> existingGrants = grantService.lambdaQuery()
				.eq(AuthRoleTemplateCapability::getRoleTemplateId, role.getId())
				.list();
		Set<Long> existingCapIds = existingGrants.stream()
				.map(AuthRoleTemplateCapability::getCapabilityId)
				.collect(Collectors.toSet());

		int added = 0;
		int removed = 0;

		switch (action) {
			case "GRANT_ALL" -> {
				for (AuthCapability cap : allCaps) {
					if (!existingCapIds.contains(cap.getId())) {
						AuthRoleTemplateCapability grant = new AuthRoleTemplateCapability();
						grant.setRoleTemplateId(role.getId());
						grant.setCapabilityId(cap.getId());
						grantService.save(grant);
						added++;
					}
				}
			}
			case "REVOKE_ALL" -> {
				if (!existingGrants.isEmpty()) {
					grantService.removeBatchByIds(existingGrants.stream().map(AuthRoleTemplateCapability::getId).toList());
					removed = existingGrants.size();
				}
			}
			case "RESOURCE_GRANT" -> {
				String res = request.getResource();
				if (res == null || res.isBlank()) {
					throw new BusinessException("INVALID_RESOURCE", "Resource parameter is required for RESOURCE_GRANT");
				}
				List<AuthCapability> targetCaps = allCaps.stream()
						.filter(c -> res.equalsIgnoreCase(c.getResource()))
						.toList();
				for (AuthCapability cap : targetCaps) {
					if (!existingCapIds.contains(cap.getId())) {
						AuthRoleTemplateCapability grant = new AuthRoleTemplateCapability();
						grant.setRoleTemplateId(role.getId());
						grant.setCapabilityId(cap.getId());
						grantService.save(grant);
						added++;
					}
				}
			}
			case "RESOURCE_REVOKE" -> {
				String res = request.getResource();
				if (res == null || res.isBlank()) {
					throw new BusinessException("INVALID_RESOURCE", "Resource parameter is required for RESOURCE_REVOKE");
				}
				Set<Long> resCapIds = allCaps.stream()
						.filter(c -> res.equalsIgnoreCase(c.getResource()))
						.map(AuthCapability::getId)
						.collect(Collectors.toSet());
				List<Long> toRemoveIds = existingGrants.stream()
						.filter(g -> resCapIds.contains(g.getCapabilityId()))
						.map(AuthRoleTemplateCapability::getId)
						.toList();
				if (!toRemoveIds.isEmpty()) {
					grantService.removeBatchByIds(toRemoveIds);
					removed = toRemoveIds.size();
				}
			}
			case "SET" -> {
				Set<Long> desired = request.getCapabilityIds() != null
						? new HashSet<>(request.getCapabilityIds())
						: Collections.emptySet();

				List<Long> toRemove = existingGrants.stream()
						.filter(g -> !desired.contains(g.getCapabilityId()))
						.map(AuthRoleTemplateCapability::getId)
						.toList();
				if (!toRemove.isEmpty()) {
					grantService.removeBatchByIds(toRemove);
					removed = toRemove.size();
				}

				for (Long capId : desired) {
					if (!existingCapIds.contains(capId)) {
						AuthRoleTemplateCapability grant = new AuthRoleTemplateCapability();
						grant.setRoleTemplateId(role.getId());
						grant.setCapabilityId(capId);
						grantService.save(grant);
						added++;
					}
				}
			}
			default -> throw new BusinessException("INVALID_ACTION", "Unknown bulk action: " + action);
		}

		auditLogService.record(
				0L,
				"ADMIN",
				"RBAC_BULK_" + action,
				"AUTH_ROLE_TEMPLATE",
				role.getId(),
				"Bulk " + action + " for " + role.getName() + " (+ " + added + ", - " + removed + ")",
				"127.0.0.1"
		);

		return Map.of(
				"roleTemplateId", role.getId(),
				"roleName", role.getName(),
				"action", action,
				"addedGrants", added,
				"removedGrants", removed
		);
	}

	@Override
	public RbacSimulationResult simulate(RbacSimulationRequest request) {
		AuthRoleTemplate role;
		if (request.getRoleTemplateId() != null) {
			role = requireRole(request.getRoleTemplateId());
		} else if (request.getRoleName() != null && !request.getRoleName().isBlank()) {
			role = roleTemplateService.lambdaQuery()
					.eq(AuthRoleTemplate::getName, request.getRoleName().trim())
					.one();
			if (role == null) {
				return RbacSimulationResult.builder()
						.permitted(false)
						.roleName(request.getRoleName())
						.reason("Role template not found: " + request.getRoleName())
						.evaluationTimestamp(LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME))
						.build();
			}
		} else {
			throw new BusinessException("MISSING_ROLE", "Role ID or name is required for simulation");
		}

		// SuperAdmin bypass
		if ("SUPER_ADMIN".equalsIgnoreCase(role.getName())) {
			return RbacSimulationResult.builder()
					.permitted(true)
					.roleName(role.getName())
					.roleTemplateId(role.getId())
					.evaluatedCode(request.getCapabilityCode() != null ? request.getCapabilityCode() : "*:*")
					.reason("SUPER_ADMIN role holds unconditional operational override access")
					.evaluationTimestamp(LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME))
					.build();
		}

		// Match capability
		AuthCapability targetCap = null;
		if (request.getCapabilityCode() != null && !request.getCapabilityCode().isBlank()) {
			targetCap = capabilityService.lambdaQuery()
					.eq(AuthCapability::getCode, request.getCapabilityCode().trim())
					.one();
		} else if (request.getResource() != null && request.getAction() != null) {
			targetCap = capabilityService.lambdaQuery()
					.eq(AuthCapability::getResource, request.getResource().trim())
					.eq(AuthCapability::getAction, request.getAction().trim())
					.one();
		}

		if (targetCap == null) {
			return RbacSimulationResult.builder()
					.permitted(false)
					.roleName(role.getName())
					.roleTemplateId(role.getId())
					.evaluatedCode(request.getCapabilityCode())
					.reason("Requested capability does not exist in master governance registry")
					.evaluationTimestamp(LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME))
					.build();
		}

		boolean hasGrant = grantService.lambdaQuery()
				.eq(AuthRoleTemplateCapability::getRoleTemplateId, role.getId())
				.eq(AuthRoleTemplateCapability::getCapabilityId, targetCap.getId())
				.exists();

		// Check active ephemeral grants for the user if username provided
		boolean grantedViaEphemeral = false;
		com.peggy.base.auth.dto.AuthEphemeralGrantDTO matchedEphemeralDto = null;
		String ephemeralReason = null;

		if (request.getUsername() != null && !request.getUsername().isBlank()) {
			LocalDateTime now = LocalDateTime.now();
			List<com.peggy.base.auth.entity.AuthEphemeralGrant> userGrants = ephemeralGrantMapper.selectList(
					new LambdaQueryWrapper<com.peggy.base.auth.entity.AuthEphemeralGrant>()
							.eq(com.peggy.base.auth.entity.AuthEphemeralGrant::getGranteeUsername, request.getUsername().trim())
							.eq(com.peggy.base.auth.entity.AuthEphemeralGrant::getStatus, "ACTIVE")
							.gt(com.peggy.base.auth.entity.AuthEphemeralGrant::getExpiresAt, now)
			);

			for (com.peggy.base.auth.entity.AuthEphemeralGrant eg : userGrants) {
				boolean matches = false;
				if ("CAPABILITY".equalsIgnoreCase(eg.getGrantType())) {
					matches = targetCap.getCode().equalsIgnoreCase(eg.getCapabilityCode());
				} else if ("ROLE_DELEGATION".equalsIgnoreCase(eg.getGrantType()) && eg.getRoleTemplateId() != null) {
					matches = grantService.lambdaQuery()
							.eq(AuthRoleTemplateCapability::getRoleTemplateId, eg.getRoleTemplateId())
							.eq(AuthRoleTemplateCapability::getCapabilityId, targetCap.getId())
							.exists();
				}

				if (matches) {
					grantedViaEphemeral = true;
					matchedEphemeralDto = ephemeralGrantConverter.toDto(eg);
					long remSeconds = java.time.Duration.between(now, eg.getExpiresAt()).getSeconds();
					matchedEphemeralDto.setRemainingSeconds(Math.max(0, remSeconds));
					matchedEphemeralDto.setIsExpired(false);
					long remMins = remSeconds / 60;
					ephemeralReason = "Permission GRANTED via active temporal ephemeral grant ("
							+ eg.getGrantType() + ": " + (eg.getCapabilityCode() != null ? eg.getCapabilityCode() : eg.getRoleName())
							+ ", " + remMins + "m remaining; justification: \"" + eg.getJustification() + "\")";
					break;
				}
			}
		}

		boolean permitted = hasGrant || grantedViaEphemeral;
		String finalReason;
		if (grantedViaEphemeral) {
			finalReason = ephemeralReason;
		} else if (hasGrant) {
			finalReason = "Permission explicitly GRANTED via role template assignment (" + role.getName() + ")";
		} else {
			finalReason = "Permission DENIED: capability is not assigned to role " + role.getName()
					+ (request.getUsername() != null ? " and no active ephemeral grant found for " + request.getUsername() : "");
		}

		return RbacSimulationResult.builder()
				.permitted(permitted)
				.roleName(role.getName())
				.roleTemplateId(role.getId())
				.username(request.getUsername())
				.evaluatedCode(targetCap.getCode())
				.matchedCapability(capabilityConverter.toDto(targetCap))
				.reason(finalReason)
				.grantedViaEphemeral(grantedViaEphemeral)
				.activeEphemeralGrant(matchedEphemeralDto)
				.evaluationTimestamp(LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME))
				.build();
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Map<String, Object> applyPreset(RbacPresetRequest request) {
		AuthRoleTemplate role = requireRole(request.getRoleTemplateId());
		String presetKey = request.getPresetKey().toUpperCase();

		List<AuthCapability> allCaps = capabilityService.list();

		List<Long> targetCapIds = new ArrayList<>();
		switch (presetKey) {
			case "ZERO_TRUST" -> targetCapIds = Collections.emptyList();
			case "FULL_ADMIN" -> targetCapIds = allCaps.stream().map(AuthCapability::getId).toList();
			case "AUDITOR" -> targetCapIds = allCaps.stream()
					.filter(c -> "read".equalsIgnoreCase(c.getAction())
							|| "export".equalsIgnoreCase(c.getAction())
							|| "audit".equalsIgnoreCase(c.getAction())
							|| "audit_flag".equalsIgnoreCase(c.getAction())
							|| "reconcile".equalsIgnoreCase(c.getAction()))
					.map(AuthCapability::getId)
					.toList();
			case "MODERATOR" -> targetCapIds = allCaps.stream()
					.filter(c -> "pockets".equalsIgnoreCase(c.getResource())
							|| "users".equalsIgnoreCase(c.getResource())
							|| "rules".equalsIgnoreCase(c.getResource())
							|| "masterdata".equalsIgnoreCase(c.getResource()))
					.filter(c -> !"delete".equalsIgnoreCase(c.getAction()))
					.map(AuthCapability::getId)
					.toList();
			case "SUPPORT" -> targetCapIds = allCaps.stream()
					.filter(c -> ("users".equalsIgnoreCase(c.getResource()) && "read".equalsIgnoreCase(c.getAction()))
							|| ("pockets".equalsIgnoreCase(c.getResource()) && "read".equalsIgnoreCase(c.getAction()))
							|| ("transactions".equalsIgnoreCase(c.getResource()) && "read".equalsIgnoreCase(c.getAction())))
					.map(AuthCapability::getId)
					.toList();
			case "LEAST_PRIVILEGE" -> targetCapIds = allCaps.stream()
					.filter(c -> "read".equalsIgnoreCase(c.getAction()))
					.filter(c -> !"security".equalsIgnoreCase(c.getResource()) && !"telemetry".equalsIgnoreCase(c.getResource()))
					.map(AuthCapability::getId)
					.toList();
			default -> throw new BusinessException("INVALID_PRESET", "Unknown governance preset: " + presetKey);
		}

		RbacBulkAssignRequest bulkReq = RbacBulkAssignRequest.builder()
				.roleTemplateId(role.getId())
				.action("SET")
				.capabilityIds(targetCapIds)
				.build();

		bulkAssign(bulkReq);

		return Map.of(
				"roleTemplateId", role.getId(),
				"roleName", role.getName(),
				"presetKey", presetKey,
				"appliedCapabilitiesCount", targetCapIds.size(),
				"message", "Preset " + presetKey + " applied successfully (" + targetCapIds.size() + " capabilities granted)"
		);
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Map<String, Object> seedDefaultsIfEmpty() {
		List<AuthCapability> existingCaps = capabilityService.list();
		Map<String, AuthCapability> capByCode = new HashMap<>();

		if (existingCaps.isEmpty()) {
			List<AuthCapability> seeds = List.of(
					createCap("pockets:read", "pockets", "read", "View pocket balances, types, and allocation shares"),
					createCap("pockets:write", "pockets", "write", "Create or edit master pocket structural templates"),
					createCap("pockets:moderate", "pockets", "moderate", "Moderate pocket activities or lock allocations"),
					createCap("pockets:delete", "pockets", "delete", "Purge unlinked orphan pocket records"),

					createCap("users:read", "users", "read", "Inspect user accounts, identities, and subscription tiers"),
					createCap("users:write", "users", "write", "Modify user profile attributes and subscription upgrades"),
					createCap("users:suspend", "users", "suspend", "Suspend or activate user app accounts"),
					createCap("users:export", "users", "export", "Export user registries and compliance datasets"),

					createCap("transactions:read", "transactions", "read", "View multi-pocket transactional ledgers and split bill logs"),
					createCap("transactions:export", "transactions", "export", "Export ledger CSV / Excel sheets for audits"),
					createCap("transactions:audit", "transactions", "audit", "Flag, unflag, and annotate transactions for reconciliation"),

					createCap("reports:read", "reports", "read", "View historical balance reports and category aggregations"),
					createCap("reports:export", "reports", "export", "Download audit reports and tax summaries"),
					createCap("reports:generate", "reports", "generate", "Trigger on-demand monthly financial report generation"),

					createCap("masterdata:read", "masterdata", "read", "Inspect institutions, merchants, currencies, and categories"),
					createCap("masterdata:write", "masterdata", "write", "Add, update, or deprecate master data catalog entities"),
					createCap("masterdata:approve", "masterdata", "approve", "Approve or reject community master data requests"),

					createCap("rules:read", "rules", "read", "View merchant auto-categorization and rule engine patterns"),
					createCap("rules:write", "rules", "write", "Edit regex matching strings and budget allocation rules"),
					createCap("rules:deploy", "rules", "deploy", "Deploy rule engine versions to client runtime cache"),

					createCap("telemetry:read", "telemetry", "read", "Monitor WebSocket telemetry, SLA probes, and latency heatmaps"),
					createCap("telemetry:cache_manage", "telemetry", "cache_manage", "Inspect and evict Redis cache keys and namespaces"),
					createCap("telemetry:jobs_manage", "telemetry", "jobs_manage", "Trigger, pause, or reschedule background cron jobs"),
					createCap("telemetry:probes_manage", "telemetry", "probes_manage", "Configure synthetic SLA probes and latency monitors"),

					createCap("audit:read", "audit", "read", "View admin action audit log trails and change diffs"),
					createCap("audit:export", "audit", "export", "Export cryptographically signed compliance audit logs"),

					createCap("data_quality:read", "data_quality", "read", "Inspect Data Quality Center anomalies, checks, and findings"),
					createCap("data_quality:reconcile", "data_quality", "reconcile", "Trigger automated ledger reconciliation routines"),
					createCap("data_quality:resolve", "data_quality", "resolve", "Mark data anomalies as resolved or dismissed"),

					createCap("fraud:read", "fraud", "read", "Inspect Behavioral Fraud Review Center alerts, score breakdowns, and review history"),
					createCap("fraud:review", "fraud", "review", "Record fraud review verdicts (confirm, false positive, escalate, reopen)"),

					createCap("security:rbac_manage", "security", "rbac_manage", "Configure role templates and granular capability matrix grants"),
					createCap("security:simulate_policy", "security", "simulate_policy", "Simulate role authorization and policy checks")
			);

			capabilityService.saveBatch(seeds);
			existingCaps = capabilityService.list();
		}

		for (AuthCapability c : existingCaps) {
			capByCode.put(c.getCode(), c);
		}

		List<AuthRoleTemplate> existingRoles = roleTemplateService.list();
		if (existingRoles.isEmpty()) {
			List<AuthRoleTemplate> roles = List.of(
					createRole("SUPER_ADMIN", "Unrestricted administrative control across all Peggy platform capabilities"),
					createRole("FINANCE_AUDITOR", "Financial data inspection, historical balance review, ledger exports, and data quality audits"),
					createRole("OPERATIONS_MODERATOR", "Day-to-day community moderation, user status management, pocket moderation, and master data approval"),
					createRole("SYSTEM_ENGINEER", "DevOps infrastructure, Redis cache inspection, scheduled jobs console, and synthetic SLA telemetry"),
					createRole("READ_ONLY_VIEWER", "Safe read-only stakeholder view for compliance and operational monitoring"),
					createRole("CUSTOMER_SUPPORT", "Customer service representative with user and pocket lookup capabilities")
			);
			roleTemplateService.saveBatch(roles);
			existingRoles = roleTemplateService.list();
		}

		// Seed initial sensible grants for roles if empty
		if (grantService.count() == 0) {
			List<AuthRoleTemplateCapability> grants = new ArrayList<>();
			for (AuthRoleTemplate r : existingRoles) {
				switch (r.getName()) {
					case "SUPER_ADMIN" -> {
						for (AuthCapability c : existingCaps) {
							grants.add(createGrant(r.getId(), c.getId()));
						}
					}
					case "FINANCE_AUDITOR" -> {
						for (AuthCapability c : existingCaps) {
							if (c.getCode().startsWith("reports:")
									|| c.getCode().startsWith("transactions:")
									|| c.getCode().startsWith("data_quality:")
									|| c.getCode().startsWith("fraud:")
									|| c.getCode().equals("pockets:read")
									|| c.getCode().equals("audit:read")) {
								grants.add(createGrant(r.getId(), c.getId()));
							}
						}
					}
					case "OPERATIONS_MODERATOR" -> {
						for (AuthCapability c : existingCaps) {
							if (c.getCode().startsWith("pockets:")
									|| c.getCode().startsWith("users:")
									|| c.getCode().startsWith("rules:")
									|| c.getCode().startsWith("masterdata:")) {
								if (!c.getCode().equals("pockets:delete")) {
									grants.add(createGrant(r.getId(), c.getId()));
								}
							}
						}
					}
					case "SYSTEM_ENGINEER" -> {
						for (AuthCapability c : existingCaps) {
							if (c.getCode().startsWith("telemetry:")
									|| c.getCode().startsWith("audit:")
									|| c.getCode().equals("data_quality:read")) {
								grants.add(createGrant(r.getId(), c.getId()));
							}
						}
					}
					case "READ_ONLY_VIEWER" -> {
						for (AuthCapability c : existingCaps) {
							if (c.getAction().equals("read") && !c.getResource().equals("security")) {
								grants.add(createGrant(r.getId(), c.getId()));
							}
						}
					}
					case "CUSTOMER_SUPPORT" -> {
						for (AuthCapability c : existingCaps) {
							if (c.getCode().equals("users:read")
									|| c.getCode().equals("pockets:read")
									|| c.getCode().equals("transactions:read")) {
								grants.add(createGrant(r.getId(), c.getId()));
							}
						}
					}
				}
			}
			if (!grants.isEmpty()) {
				grantService.saveBatch(grants);
			}
		}

		return Map.of(
				"capabilitiesSeeded", existingCaps.size(),
				"rolesSeeded", existingRoles.size(),
				"totalGrants", grantService.count()
		);
	}

	private AuthRoleTemplate requireRole(Long id) {
		AuthRoleTemplate role = roleTemplateService.getById(id);
		if (role == null) {
			throw new BusinessException("AUTH_ROLE_TEMPLATE_NOT_FOUND", "Role template not found: " + id);
		}
		return role;
	}

	private AuthCapability requireCapability(Long id) {
		AuthCapability cap = capabilityService.getById(id);
		if (cap == null) {
			throw new BusinessException("AUTH_CAPABILITY_NOT_FOUND", "Capability not found: " + id);
		}
		return cap;
	}

	private AuthCapability createCap(String code, String resource, String action, String description) {
		AuthCapability c = new AuthCapability();
		c.setCode(code);
		c.setResource(resource);
		c.setAction(action);
		c.setDescription(description);
		return c;
	}

	private AuthRoleTemplate createRole(String name, String description) {
		AuthRoleTemplate r = new AuthRoleTemplate();
		r.setName(name);
		r.setDescription(description);
		return r;
	}

	private AuthRoleTemplateCapability createGrant(Long roleId, Long capId) {
		AuthRoleTemplateCapability g = new AuthRoleTemplateCapability();
		g.setRoleTemplateId(roleId);
		g.setCapabilityId(capId);
		return g;
	}
}
