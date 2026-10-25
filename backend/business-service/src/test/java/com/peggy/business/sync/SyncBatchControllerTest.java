package com.peggy.business.sync;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import com.peggy.business.sync.controller.SyncBatchController;
import com.peggy.business.sync.dto.BulkBatchSyncRequest;
import com.peggy.business.sync.dto.BulkBatchSyncResponse;
import com.peggy.business.sync.dto.BulkSyncOperationDTO;
import com.peggy.business.sync.dto.BulkSyncResultDTO;
import com.peggy.business.sync.service.BulkSyncBatchService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(MockitoExtension.class)
class SyncBatchControllerTest {

	private MockMvc mockMvc;

	@Mock
	private BulkSyncBatchService bulkSyncBatchService;

	@InjectMocks
	private SyncBatchController syncBatchController;

	private final ObjectMapper objectMapper = new ObjectMapper();

	@BeforeEach
	void setUp() {
		objectMapper.registerModule(new JavaTimeModule());
		mockMvc = MockMvcBuilders.standaloneSetup(syncBatchController).build();
	}

	@Test
	@DisplayName("POST /api/sync/batch delegates to bulkSyncBatchService and returns 200 with response")
	void testIngestBatchEndpoint() throws Exception {
		Long userId = 777L;

		BulkBatchSyncResponse mockResponse = BulkBatchSyncResponse.builder()
				.batchId("batch-101")
				.totalOperations(1)
				.syncedCount(1)
				.failedCount(0)
				.conflictCount(0)
				.duplicateCount(0)
				.processingTimeMs(12L)
				.results(List.of(
						BulkSyncResultDTO.builder()
								.operationId("op-bulk-1")
								.clientId("client-tx-1")
								.entityType("TRANSACTION")
								.serverTransactionId(888L)
								.status("SYNCED")
								.serverVersion(1)
								.message("Transaction created successfully")
								.build()
				))
				.build();

		when(bulkSyncBatchService.processBatch(eq(userId), any(BulkBatchSyncRequest.class)))
				.thenReturn(mockResponse);

		BulkBatchSyncRequest request = BulkBatchSyncRequest.builder()
				.batchId("batch-101")
				.operations(List.of(
						BulkSyncOperationDTO.builder()
								.operationId("op-bulk-1")
								.type("CREATE")
								.clientId("client-tx-1")
								.pocketId(10L)
								.amount(new BigDecimal("75000.00"))
								.transactionType("expense")
								.transactionTime(LocalDateTime.now())
								.version(1)
								.build()
				))
				.build();

		mockMvc.perform(post("/api/sync/batch")
						.header("X-User-Id", userId)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(request)))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.batchId").value("batch-101"))
				.andExpect(jsonPath("$.data.syncedCount").value(1))
				.andExpect(jsonPath("$.data.processingTimeMs").value(12))
				.andExpect(jsonPath("$.data.results[0].operationId").value("op-bulk-1"))
				.andExpect(jsonPath("$.data.results[0].serverTransactionId").value(888));
	}

	@Test
	@DisplayName("GET /api/sync/status returns UP and pipeline capabilities")
	void testGetSyncStatus() throws Exception {
		mockMvc.perform(get("/api/sync/status"))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.status").value("UP"))
				.andExpect(jsonPath("$.data.maxBatchSize").value(500));
	}
}
