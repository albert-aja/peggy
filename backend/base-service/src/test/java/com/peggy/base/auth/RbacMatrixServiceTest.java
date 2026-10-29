package com.peggy.base.auth;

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
import com.peggy.base.auth.service.impl.RbacMatrixServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.*;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RbacMatrixServiceTest {

	@Mock
	private AuthRoleTemplateService roleTemplateService;

	@Mock
	private AuthCapabilityService capabilityService;

	@Mock
	private AuthRoleTemplateCapabilityService grantService;

	@Mock
	private AuthRoleTemplateConverter roleConverter;

	@Mock
	private AuthCapabilityConverter capabilityConverter;

	@Mock
	private AuthRoleTemplateCapabilityConverter grantConverter;

	@Mock
	private AuditLogService auditLogService;

	@Mock
	private com.peggy.base.auth.mapper.AuthEphemeralGrantMapper ephemeralGrantMapper;

	@Mock
	private com.peggy.base.auth.converter.AuthEphemeralGrantConverter ephemeralGrantConverter;

	@InjectMocks
	private RbacMatrixServiceImpl rbacMatrixService;

	private AuthRoleTemplate sampleRole;
	private AuthCapability sampleCap;
	private AuthRoleTemplateCapability sampleGrant;

	@BeforeEach
	void setUp() {
		sampleRole = new AuthRoleTemplate();
		sampleRole.setId(1L);
		sampleRole.setName("FINANCE_AUDITOR");
		sampleRole.setDescription("Auditor role");

		sampleCap = new AuthCapability();
		sampleCap.setId(10L);
		sampleCap.setCode("reports:export");
		sampleCap.setResource("reports");
		sampleCap.setAction("export");
		sampleCap.setDescription("Export reports");

		sampleGrant = new AuthRoleTemplateCapability();
		sampleGrant.setId(100L);
		sampleGrant.setRoleTemplateId(1L);
		sampleGrant.setCapabilityId(10L);
	}

	@Test
	@DisplayName("getMatrix returns structured roles, capabilities, and grants")
	void testGetMatrix() {
		when(roleTemplateService.list()).thenReturn(List.of(sampleRole));
		when(capabilityService.list()).thenReturn(List.of(sampleCap));
		when(grantService.list()).thenReturn(List.of(sampleGrant));

		AuthRoleTemplateDTO roleDTO = new AuthRoleTemplateDTO();
		roleDTO.setId(1L);
		roleDTO.setName("FINANCE_AUDITOR");
		when(roleConverter.toDto(sampleRole)).thenReturn(roleDTO);

		AuthCapabilityDTO capDTO = new AuthCapabilityDTO();
		capDTO.setId(10L);
		capDTO.setCode("reports:export");
		capDTO.setResource("reports");
		capDTO.setAction("export");
		when(capabilityConverter.toDto(sampleCap)).thenReturn(capDTO);

		AuthRoleTemplateCapabilityDTO grantDTO = new AuthRoleTemplateCapabilityDTO();
		grantDTO.setId(100L);
		grantDTO.setRoleTemplateId(1L);
		grantDTO.setCapabilityId(10L);
		when(grantConverter.toDto(sampleGrant)).thenReturn(grantDTO);

		RbacMatrixDTO matrix = rbacMatrixService.getMatrix();

		assertNotNull(matrix);
		assertEquals(1, matrix.getRoles().size());
		assertEquals(1, matrix.getCapabilities().size());
		assertTrue(matrix.getGrantsByRoleId().containsKey(1L));
		assertTrue(matrix.getGrantsByRoleId().get(1L).contains(10L));
		assertEquals(1, matrix.getStats().getTotalRoles());
		assertEquals(1, matrix.getStats().getTotalCapabilities());
	}

	@Test
	@DisplayName("simulate grants access for matching capability")
	void testSimulate_Granted() {
		when(roleTemplateService.getById(1L)).thenReturn(sampleRole);

		var capLambdaMock = mock(com.baomidou.mybatisplus.extension.conditions.query.LambdaQueryChainWrapper.class);
		when(capabilityService.lambdaQuery()).thenReturn(capLambdaMock);
		when(capLambdaMock.eq(any(), any())).thenReturn(capLambdaMock);
		when(capLambdaMock.one()).thenReturn(sampleCap);

		var grantLambdaMock = mock(com.baomidou.mybatisplus.extension.conditions.query.LambdaQueryChainWrapper.class);
		when(grantService.lambdaQuery()).thenReturn(grantLambdaMock);
		when(grantLambdaMock.eq(any(), any())).thenReturn(grantLambdaMock);
		when(grantLambdaMock.exists()).thenReturn(true);

		AuthCapabilityDTO capDTO = new AuthCapabilityDTO();
		capDTO.setId(10L);
		capDTO.setCode("reports:export");
		when(capabilityConverter.toDto(sampleCap)).thenReturn(capDTO);

		RbacSimulationRequest request = RbacSimulationRequest.builder()
				.roleTemplateId(1L)
				.capabilityCode("reports:export")
				.build();

		RbacSimulationResult result = rbacMatrixService.simulate(request);

		assertNotNull(result);
		assertTrue(result.isPermitted());
		assertEquals("reports:export", result.getEvaluatedCode());
		assertEquals("FINANCE_AUDITOR", result.getRoleName());
	}

	@Test
	@DisplayName("simulate grants access automatically for SUPER_ADMIN")
	void testSimulate_SuperAdminBypass() {
		AuthRoleTemplate superAdmin = new AuthRoleTemplate();
		superAdmin.setId(99L);
		superAdmin.setName("SUPER_ADMIN");

		when(roleTemplateService.getById(99L)).thenReturn(superAdmin);

		RbacSimulationRequest request = RbacSimulationRequest.builder()
				.roleTemplateId(99L)
				.capabilityCode("system:nuclear_reset")
				.build();

		RbacSimulationResult result = rbacMatrixService.simulate(request);

		assertNotNull(result);
		assertTrue(result.isPermitted());
		assertTrue(result.getReason().contains("SUPER_ADMIN"));
	}

	@Test
	@DisplayName("toggleGrant revokes if grant exists")
	void testToggleGrant_Revoke() {
		when(roleTemplateService.getById(1L)).thenReturn(sampleRole);
		when(capabilityService.getById(10L)).thenReturn(sampleCap);
		when(grantService.getOne(any(LambdaQueryWrapper.class), eq(false))).thenReturn(sampleGrant);

		RbacToggleRequest req = RbacToggleRequest.builder()
				.roleTemplateId(1L)
				.capabilityId(10L)
				.granted(false)
				.build();

		Map<String, Object> resp = rbacMatrixService.toggleGrant(req);

		assertNotNull(resp);
		assertEquals(false, resp.get("granted"));
		verify(grantService, times(1)).removeById(100L);
	}
}
