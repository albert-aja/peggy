package com.peggy.base.discovery.sp2kp;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.audit.service.AuditLogService;
import com.peggy.base.discovery.sp2kp.controller.AdminApiDiscoveryController;
import com.peggy.base.discovery.sp2kp.dto.*;
import com.peggy.base.discovery.sp2kp.enums.VerificationStatus;
import com.peggy.base.discovery.sp2kp.service.Sp2kpCatalogService;
import com.peggy.base.discovery.sp2kp.service.Sp2kpEndpointValidatorService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockMultipartFile;

import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminApiDiscoveryControllerTest {

	@Mock
	private Sp2kpCatalogService catalogService;

	@Mock
	private Sp2kpEndpointValidatorService validatorService;

	@Mock
	private AuditLogService auditLogService;

	private AdminApiDiscoveryController controller;

	@BeforeEach
	void setUp() {
		controller = new AdminApiDiscoveryController(catalogService, validatorService, auditLogService);
	}

	@Test
	@DisplayName("POST /admin/api-discovery/runs should start discovery run and record audit log")
	void testStartDiscoveryRun() {
		DiscoveryRunDTO runDTO = DiscoveryRunDTO.builder()
				.id("run-123")
				.status("COMPLETED")
				.assetsScanned(5)
				.candidatesFound(3)
				.build();

		when(catalogService.executeDiscoveryRun(any())).thenReturn(runDTO);

		MockHttpServletRequest request = new MockHttpServletRequest();
		BaseResponse<DiscoveryRunDTO> response = controller.startDiscoveryRun(new StartRunRequest(), request);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getId()).isEqualTo("run-123");
		verify(auditLogService, times(1)).record(eq(0L), eq("ADMIN"), eq("START_DISCOVERY_RUN"), any(), any(), any(), any());
	}

	@Test
	@DisplayName("GET /admin/api-discovery/runs should return paginated runs")
	void testListRuns() {
		Page<DiscoveryRunDTO> page = new Page<>(1, 10, 1);
		page.setRecords(List.of(DiscoveryRunDTO.builder().id("run-1").status("COMPLETED").build()));

		when(catalogService.listRuns(1, 10, null)).thenReturn(page);

		BaseResponse<Page<DiscoveryRunDTO>> response = controller.listRuns(1, 10, null);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getRecords()).hasSize(1);
	}

	@Test
	@DisplayName("GET /admin/api-discovery/endpoints should return filtered endpoints")
	void testListEndpoints() {
		Page<EndpointCatalogDTO> page = new Page<>(1, 10, 1);
		page.setRecords(List.of(
				EndpointCatalogDTO.builder()
						.id("ep-1")
						.path("/report/api/average-price/generate-perbandingan-harga")
						.httpMethod("POST")
						.verificationStatus("UNVERIFIED")
						.build()
		));

		when(catalogService.listEndpoints(1, 10, null, null, null, null, null, null)).thenReturn(page);

		BaseResponse<Page<EndpointCatalogDTO>> response = controller.listEndpoints(1, 10, null, null, null, null, null, null);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getRecords().get(0).getPath()).contains("generate-perbandingan-harga");
	}

	@Test
	@DisplayName("POST /admin/api-discovery/imports/har should accept valid HAR and return import summary")
	void testImportHarFile() throws Exception {
		MockMultipartFile file = new MockMultipartFile(
				"file",
				"sp2kp-session.har",
				"application/json",
				"{\"log\":{\"version\":\"1.2\",\"entries\":[]}}".getBytes(StandardCharsets.UTF_8)
		);

		HarImportResultDTO importResult = HarImportResultDTO.builder()
				.fileName("sp2kp-session.har")
				.matchingRequestsFound(2)
				.newEndpointsAdded(2)
				.build();

		when(catalogService.importHar(any(), eq("sp2kp-session.har"))).thenReturn(importResult);

		MockHttpServletRequest request = new MockHttpServletRequest();
		BaseResponse<HarImportResultDTO> response = controller.importHarFile(file, request);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getMatchingRequestsFound()).isEqualTo(2);
		verify(auditLogService, times(1)).record(eq(0L), eq("ADMIN"), eq("IMPORT_HAR_FILE"), any(), any(), any(), any());
	}

	@Test
	@DisplayName("POST /admin/api-discovery/endpoints/{id}/validate should run validation and return outcome")
	void testValidateEndpoint() {
		ValidationResultDTO valResult = ValidationResultDTO.builder()
				.endpointId("ep-1")
				.path("/report/api/average-price/generate-perbandingan-harga")
				.httpMethod("POST")
				.status(VerificationStatus.VERIFIED_SUCCESS)
				.httpStatus(200)
				.verifiedAt(LocalDateTime.now())
				.build();

		when(validatorService.validateEndpoint(eq("ep-1"), any())).thenReturn(valResult);

		MockHttpServletRequest request = new MockHttpServletRequest();
		ValidateEndpointRequest reqDto = ValidateEndpointRequest.builder().operatorApproved(true).build();
		BaseResponse<ValidationResultDTO> response = controller.validateEndpoint("ep-1", reqDto, request);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getStatus()).isEqualTo(VerificationStatus.VERIFIED_SUCCESS);
		verify(auditLogService, times(1)).record(eq(0L), eq("ADMIN"), eq("VALIDATE_ENDPOINT"), any(), any(), any(), any());
	}

	@Test
	@DisplayName("GET /admin/api-discovery/changes should return detected change events")
	void testListChanges() {
		Page<EndpointChangeEventDTO> page = new Page<>(1, 10, 1);
		page.setRecords(List.of(
				EndpointChangeEventDTO.builder()
						.id("ev-1")
						.endpointId("ep-1")
						.changeType("NEW_ENDPOINT")
						.description("Newly discovered API endpoint")
						.build()
		));

		when(catalogService.listChanges(1, 10, null, null)).thenReturn(page);

		BaseResponse<Page<EndpointChangeEventDTO>> response = controller.listChanges(1, 10, null, null);

		assertThat(response.isSuccess()).isTrue();
		assertThat(response.getData().getRecords().get(0).getChangeType()).isEqualTo("NEW_ENDPOINT");
	}
}
