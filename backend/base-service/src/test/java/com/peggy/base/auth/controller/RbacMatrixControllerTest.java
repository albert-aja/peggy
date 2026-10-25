package com.peggy.base.auth.controller;

import com.peggy.base.auth.dto.RbacMatrixDTO;
import com.peggy.base.auth.dto.RbacStatsDTO;
import com.peggy.base.auth.dto.RbacToggleRequest;
import com.peggy.base.auth.service.RbacMatrixService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class RbacMatrixControllerTest {

	@Mock
	private RbacMatrixService rbacMatrixService;

	@InjectMocks
	private RbacMatrixController rbacMatrixController;

	@Test
	@DisplayName("getMatrix returns ok BaseResponse with matrix payload")
	void testGetMatrix() {
		RbacMatrixDTO mockMatrix = RbacMatrixDTO.builder()
				.roles(Collections.emptyList())
				.capabilities(Collections.emptyList())
				.grantsByRoleId(Collections.emptyMap())
				.stats(RbacStatsDTO.builder().totalRoles(0).build())
				.build();

		when(rbacMatrixService.getMatrix()).thenReturn(mockMatrix);

		BaseResponse<RbacMatrixDTO> response = rbacMatrixController.getMatrix();

		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertNotNull(response.getData());
	}

	@Test
	@DisplayName("toggleGrant returns ok BaseResponse with result map")
	void testToggleGrant() {
		when(rbacMatrixService.toggleGrant(any())).thenReturn(Map.of("granted", true));

		RbacToggleRequest request = RbacToggleRequest.builder()
				.roleTemplateId(1L)
				.capabilityId(2L)
				.granted(true)
				.build();

		BaseResponse<Map<String, Object>> response = rbacMatrixController.toggleGrant(request);

		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertEquals(true, response.getData().get("granted"));
	}
}
