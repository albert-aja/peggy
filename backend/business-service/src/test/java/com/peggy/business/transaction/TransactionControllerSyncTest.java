package com.peggy.business.transaction;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.transaction.controller.TransactionController;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.dto.TransactionBatchSyncRequest;
import com.peggy.business.transaction.dto.TransactionBatchSyncResponse;
import com.peggy.business.transaction.dto.TransactionSyncOperationDTO;
import com.peggy.business.transaction.dto.TransactionSyncResultDTO;
import com.peggy.business.transaction.service.TransactionService;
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
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(MockitoExtension.class)
class TransactionControllerSyncTest {

	private MockMvc mockMvc;

	@Mock
	private TransactionService transactionService;

	@Mock
	private TransactionConverter transactionConverter;

	@Mock
	private com.peggy.business.infrastructure.cache.RedisService redisService;

	@InjectMocks
	private TransactionController transactionController;

	private final ObjectMapper objectMapper = new ObjectMapper();

	@BeforeEach
	void setUp() {
		mockMvc = MockMvcBuilders.standaloneSetup(transactionController).build();
	}

	@Test
	@DisplayName("POST /api/transactions/sync delegates to transactionService with trusted X-User-Id")
	void testSyncBatchEndpoint() throws Exception {
		Long userId = 42L;

		TransactionBatchSyncResponse mockResponse = TransactionBatchSyncResponse.builder()
				.results(List.of(
						TransactionSyncResultDTO.builder()
								.operationId("op-123")
								.clientId("tx-uuid-123")
								.serverTransactionId(999L)
								.status("SYNCED")
								.serverVersion(1)
								.message("Transaction created successfully")
								.build()
				))
				.build();

		when(transactionService.syncBatch(eq(userId), any(TransactionBatchSyncRequest.class)))
				.thenReturn(mockResponse);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId("op-123")
								.type("CREATE")
								.clientId("tx-uuid-123")
								.pocketId(1L)
								.amount(new BigDecimal("100.00"))
								.transactionType("expense")
								.build()
				))
				.build();

		mockMvc.perform(post("/api/transactions/sync")
						.header("X-User-Id", userId)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(request)))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.results[0].operationId").value("op-123"))
				.andExpect(jsonPath("$.data.results[0].status").value("SYNCED"))
				.andExpect(jsonPath("$.data.results[0].serverTransactionId").value(999));
	}
}
