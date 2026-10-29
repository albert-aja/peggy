package com.peggy.base.auth;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.auth.converter.AuthEphemeralGrantConverter;
import com.peggy.base.auth.dto.AuthEphemeralGrantDTO;
import com.peggy.base.auth.dto.CreateEphemeralGrantRequest;
import com.peggy.base.auth.dto.EphemeralGrantsStatsDTO;
import com.peggy.base.auth.dto.RevokeEphemeralGrantRequest;
import com.peggy.base.auth.entity.AuthCapability;
import com.peggy.base.auth.entity.AuthEphemeralGrant;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import com.peggy.base.auth.mapper.AuthCapabilityMapper;
import com.peggy.base.auth.mapper.AuthEphemeralGrantMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateCapabilityMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateMapper;
import com.peggy.base.auth.service.impl.AuthEphemeralGrantServiceImpl;
import com.peggy.base.common.exception.BusinessException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthEphemeralGrantServiceTest {

	@Mock
	private AuthEphemeralGrantMapper grantMapper;

	@Mock
	private AuthCapabilityMapper capabilityMapper;

	@Mock
	private AuthRoleTemplateMapper roleTemplateMapper;

	@Mock
	private AuthRoleTemplateCapabilityMapper roleTemplateCapabilityMapper;

	@Mock
	private AuthEphemeralGrantConverter grantConverter;

	@Mock
	private AuditLogService auditLogService;

	@InjectMocks
	private AuthEphemeralGrantServiceImpl grantService;

	private AuthEphemeralGrant activeGrant;
	private AuthCapability sampleCap;
	private AuthRoleTemplate sampleRole;

	@BeforeEach
	void setUp() {
		org.springframework.test.util.ReflectionTestUtils.setField(grantService, "baseMapper", grantMapper);

		sampleCap = new AuthCapability();
		sampleCap.setId(10L);
		sampleCap.setCode("reports:export");
		sampleCap.setResource("reports");
		sampleCap.setAction("export");

		sampleRole = new AuthRoleTemplate();
		sampleRole.setId(2L);
		sampleRole.setName("FINANCE_AUDITOR");

		activeGrant = new AuthEphemeralGrant();
		activeGrant.setId(100L);
		activeGrant.setGrantType("CAPABILITY");
		activeGrant.setGranteeUsername("auditor_test");
		activeGrant.setCapabilityId(10L);
		activeGrant.setCapabilityCode("reports:export");
		activeGrant.setStatus("ACTIVE");
		activeGrant.setTtlSeconds(7200L);
		activeGrant.setStartsAt(LocalDateTime.now().minusMinutes(10));
		activeGrant.setExpiresAt(LocalDateTime.now().plusHours(2));
		activeGrant.setJustification("External audit window");
		activeGrant.setGrantedBy("admin");
	}

	@Test
	@DisplayName("createGrant successfully creates and logs capability elevation")
	void testCreateGrant_Capability() {
		when(capabilityMapper.selectOne(any(LambdaQueryWrapper.class))).thenReturn(sampleCap);
		when(grantMapper.insert(any(AuthEphemeralGrant.class))).thenReturn(1);
		when(grantConverter.toDto(any(AuthEphemeralGrant.class))).thenAnswer(invocation -> {
			AuthEphemeralGrant g = invocation.getArgument(0);
			return AuthEphemeralGrantDTO.builder()
					.id(101L)
					.grantType(g.getGrantType())
					.granteeUsername(g.getGranteeUsername())
					.capabilityCode(g.getCapabilityCode())
					.status(g.getStatus())
					.ttlSeconds(g.getTtlSeconds())
					.startsAt(g.getStartsAt())
					.expiresAt(g.getExpiresAt())
					.justification(g.getJustification())
					.grantedBy(g.getGrantedBy())
					.build();
		});

		CreateEphemeralGrantRequest req = CreateEphemeralGrantRequest.builder()
				.grantType("CAPABILITY")
				.granteeUsername("analyst_jane")
				.capabilityCode("reports:export")
				.ttlSeconds(3600L)
				.justification("Emergency monthly tax reconciliation")
				.grantedBy("security_lead")
				.build();

		AuthEphemeralGrantDTO result = grantService.createGrant(req);

		assertNotNull(result);
		assertEquals("CAPABILITY", result.getGrantType());
		assertEquals("analyst_jane", result.getGranteeUsername());
		assertEquals("reports:export", result.getCapabilityCode());
		assertEquals("ACTIVE", result.getStatus());
		verify(auditLogService, times(1)).record(any(), any(), eq("EPHEMERAL_GRANT_CREATED"), any(), any(), any(), any());
	}

	@Test
	@DisplayName("createGrant rejects missing justification")
	void testCreateGrant_MissingJustification() {
		CreateEphemeralGrantRequest req = CreateEphemeralGrantRequest.builder()
				.grantType("CAPABILITY")
				.granteeUsername("analyst_jane")
				.capabilityCode("reports:export")
				.ttlSeconds(3600L)
				.justification("   ")
				.build();

		assertThrows(BusinessException.class, () -> grantService.createGrant(req));
	}

	@Test
	@DisplayName("revokeGrant successfully deactivates active grant with reason")
	void testRevokeGrant_Success() {
		when(grantMapper.selectById(100L)).thenReturn(activeGrant);
		when(grantMapper.updateById(any(AuthEphemeralGrant.class))).thenReturn(1);
		when(grantConverter.toDto(any(AuthEphemeralGrant.class))).thenAnswer(invocation -> {
			AuthEphemeralGrant g = invocation.getArgument(0);
			return AuthEphemeralGrantDTO.builder()
					.id(g.getId())
					.status(g.getStatus())
					.revocationReason(g.getRevocationReason())
					.revokedBy(g.getRevokedBy())
					.build();
		});

		RevokeEphemeralGrantRequest req = RevokeEphemeralGrantRequest.builder()
				.revocationReason("Audit review concluded early")
				.revokedBy("lead_auditor")
				.build();

		AuthEphemeralGrantDTO revoked = grantService.revokeGrant(100L, req);

		assertNotNull(revoked);
		assertEquals("REVOKED", revoked.getStatus());
		assertEquals("Audit review concluded early", revoked.getRevocationReason());
		verify(auditLogService, times(1)).record(any(), any(), eq("EPHEMERAL_GRANT_REVOKED"), any(), eq(100L), any(), any());
	}

	@Test
	@DisplayName("reapExpiredGrants updates overdue grants to EXPIRED")
	void testReapExpiredGrants() {
		AuthEphemeralGrant expiredGrant = new AuthEphemeralGrant();
		expiredGrant.setId(102L);
		expiredGrant.setGrantType("CAPABILITY");
		expiredGrant.setGranteeUsername("temp_user");
		expiredGrant.setCapabilityCode("users:export");
		expiredGrant.setStatus("ACTIVE");
		expiredGrant.setExpiresAt(LocalDateTime.now().minusHours(1));

		when(grantMapper.selectList(any(LambdaQueryWrapper.class))).thenReturn(List.of(expiredGrant));
		when(grantMapper.updateById(any(AuthEphemeralGrant.class))).thenReturn(1);

		int reaped = grantService.reapExpiredGrants();

		assertEquals(1, reaped);
		assertEquals("EXPIRED", expiredGrant.getStatus());
		verify(auditLogService, times(1)).record(any(), eq("SYSTEM"), eq("EPHEMERAL_GRANT_EXPIRED"), any(), eq(102L), any(), any());
	}

	@Test
	@DisplayName("getStats returns aggregated counts")
	void testGetStats() {
		when(grantMapper.selectList(isNull())).thenReturn(List.of(activeGrant));
		when(grantMapper.selectList(isNotNull())).thenReturn(List.of());

		EphemeralGrantsStatsDTO stats = grantService.getStats();

		assertNotNull(stats);
		assertEquals(1, stats.getTotalCount());
		assertEquals(1, stats.getActiveCount());
		assertEquals(1, stats.getCapabilityGrantsCount());
	}
}
