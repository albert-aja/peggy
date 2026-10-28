package com.peggy.base.auth;

import com.peggy.base.auth.entity.AuthCapability;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import com.peggy.base.auth.mapper.AuthCapabilityMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateCapabilityMapper;
import com.peggy.base.auth.rpc.RoleCapabilityRpcServiceImpl;
import org.junit.jupiter.api.Test;
import java.util.List;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class RoleCapabilityRpcServiceTest {
	@Test
	void grantsAreLiveAndMissingTemplateNeverHasPermissions() {
		var templates = mock(AuthRoleTemplateMapper.class);
		var grants = mock(AuthRoleTemplateCapabilityMapper.class);
		var capabilities = mock(AuthCapabilityMapper.class);
		var service = new RoleCapabilityRpcServiceImpl(templates, grants, capabilities);
		assertTrue(service.getGrantedCapabilities(1L).isEmpty());
		assertTrue(service.getGrantedCapabilities(null).isEmpty());
		verifyNoInteractions(grants, capabilities);
		AuthRoleTemplate role = new AuthRoleTemplate();
		role.setName("SUPER_ADMIN");
		when(templates.selectById(1L)).thenReturn(role);
		assertTrue(service.getGrantedCapabilities(1L).isEmpty());
		AuthRoleTemplateCapability grant = new AuthRoleTemplateCapability();
		grant.setCapabilityId(2L);
		when(grants.selectList(any())).thenReturn(List.of(grant));
		AuthCapability capability = new AuthCapability();
		capability.setCode("transactions:write");
		when(capabilities.selectBatchIds(List.of(2L))).thenReturn(List.of(capability));
		assertEquals(List.of("transactions:write"), service.getGrantedCapabilities(1L));
		when(grants.selectList(any())).thenReturn(List.of());
		assertTrue(service.getGrantedCapabilities(1L).isEmpty());
	}
}
