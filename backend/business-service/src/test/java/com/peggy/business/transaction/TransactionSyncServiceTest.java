package com.peggy.business.transaction;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.dto.*;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
import com.peggy.business.transaction.service.impl.TransactionServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class TransactionSyncServiceTest {

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private PocketService pocketService;

	private TransactionConverter transactionConverter = TransactionConverter.INSTANCE;

	private TransactionServiceImpl transactionService;

	private final Long userId = 100L;
	private final Long pocketId = 1L;

	@BeforeEach
	void setUp() {
		transactionService = spy(new TransactionServiceImpl(pocketService, transactionConverter,
				com.peggy.business.pocket.PocketEligibilityTestSupport.owners(pocketService)));
		doReturn(transactionMapper).when(transactionService).getBaseMapper();

		// Mock pocket ownership
		Pocket pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setUserId(userId);
		pocket.setBalance(new BigDecimal("100000.00"));
		when(pocketService.getById(pocketId)).thenReturn(pocket);
		when(pocketService.listByUserId(userId)).thenReturn(List.of(pocket));
	}

	@Test
	@DisplayName("CREATE operation saves transaction, increments pocket balance for income and tracks version 1")
	void testSyncCreateIncome() {
		String clientId = "tx-client-uuid-001";
		String opId = "op-001";

		// Not existing yet
		doReturn(null).when(transactionService).findByClientId(userId, clientId);
		doReturn(true).when(transactionService).save(any(Transaction.class));

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId(opId)
								.type("CREATE")
								.clientId(clientId)
								.pocketId(pocketId)
								.amount(new BigDecimal("50000.00"))
								.transactionType("income")
								.category("salary")
								.merchantName("Employer")
								.description("Bonus #Work")
								.metadata("{\"splits\":[{\"amount\":50000,\"note\":\"#bonus\"}]}")
								.transactionTime(LocalDateTime.now())
								.version(1)
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals(1, response.getResults().size());
		TransactionSyncResultDTO result = response.getResults().get(0);
		assertEquals(opId, result.getOperationId());
		assertEquals(clientId, result.getClientId());
		assertEquals("SYNCED", result.getStatus());
		assertEquals(1, result.getServerVersion());
		ArgumentCaptor<Transaction> saved = ArgumentCaptor.forClass(Transaction.class);
		verify(transactionService).save(saved.capture());
		assertEquals("Bonus #Work", transactionConverter.toDto(saved.getValue()).getDescription());
		assertEquals(List.of("work", "bonus"), transactionConverter.toDto(saved.getValue()).getTags());

		// Verify pocket adjusted by +50000
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("50000.00"));
	}

	@Test
	@DisplayName("CREATE operation is idempotent: repeated delivery of existing clientId returns DUPLICATE/SYNCED")
	void testSyncCreateIdempotency() {
		String clientId = "tx-client-uuid-002";
		String opId = "op-002";

		Transaction existing = new Transaction();
		existing.setId(555L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId(clientId);
		existing.setAmount(new BigDecimal("25000.00"));
		existing.setType("expense");
		existing.setVersion(1);

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId(opId)
								.type("CREATE")
								.clientId(clientId)
								.pocketId(pocketId)
								.amount(new BigDecimal("25000.00"))
								.transactionType("expense")
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals(1, response.getResults().size());
		TransactionSyncResultDTO result = response.getResults().get(0);
		assertEquals("DUPLICATE", result.getStatus());
		assertEquals(555L, result.getServerTransactionId());
		assertEquals(1, result.getServerVersion());

		// Ensure save and pocket adjustment were NOT called again for duplicate
		verify(transactionService, never()).save(any());
		verify(pocketService, never()).adjustBalance(any(), any());
	}

	@Test
	@DisplayName("UPDATE operation with matching version succeeds and increments server version")
	void testSyncUpdateSuccess() {
		String clientId = "tx-client-uuid-003";
		String opId = "op-003";

		Transaction existing = new Transaction();
		existing.setId(777L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId(clientId);
		existing.setAmount(new BigDecimal("20000.00"));
		existing.setType("expense");
		existing.setStatus("completed");
		existing.setVersion(1);

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);
		doReturn(true).when(transactionService).updateById(any(Transaction.class));

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId(opId)
								.type("UPDATE")
								.clientId(clientId)
								.pocketId(pocketId)
								.amount(new BigDecimal("30000.00"))
								.transactionType("expense")
								.version(1) // matches server version
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals(1, response.getResults().size());
		TransactionSyncResultDTO result = response.getResults().get(0);
		assertEquals("SYNCED", result.getStatus());
		assertEquals(2, result.getServerVersion()); // incremented to 2

		// Pocket balance should reverse old -20000 (+20000) and apply new -30000
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("20000.00"));
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("-30000.00"));
	}

	@Test
	@DisplayName("UPDATE operation with version mismatch returns CONFLICT and preserves server data")
	void testSyncUpdateConflict() {
		String clientId = "tx-client-uuid-004";
		String opId = "op-004";

		Transaction existing = new Transaction();
		existing.setId(888L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId(clientId);
		existing.setAmount(new BigDecimal("40000.00"));
		existing.setType("expense");
		existing.setVersion(3); // Server is already at version 3

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId(opId)
								.type("UPDATE")
								.clientId(clientId)
								.amount(new BigDecimal("50000.00"))
								.version(1) // Client is at stale version 1
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals(1, response.getResults().size());
		TransactionSyncResultDTO result = response.getResults().get(0);
		assertEquals("CONFLICT", result.getStatus());
		assertEquals(3, result.getServerVersion());
		assertNotNull(result.getCurrentServerData());
		assertEquals(new BigDecimal("40000.00"), result.getCurrentServerData().getAmount());

		// No update or balance change should occur
		verify(transactionService, never()).updateById(any());
	}

	@Test
	@DisplayName("DELETE operation reverses pocket balance and soft-deletes")
	void testSyncDeleteSuccess() {
		String clientId = "tx-client-uuid-005";
		String opId = "op-005";

		Transaction existing = new Transaction();
		existing.setId(999L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId(clientId);
		existing.setAmount(new BigDecimal("15000.00"));
		existing.setType("expense");
		existing.setStatus("completed");
		existing.setVersion(2);

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);
		doReturn(true).when(transactionService).removeById(999L);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId(opId)
								.type("DELETE")
								.clientId(clientId)
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals(1, response.getResults().size());
		TransactionSyncResultDTO result = response.getResults().get(0);
		assertEquals("SYNCED", result.getStatus());

		// Verify pocket balance reversed: -(-15000) = +15000
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("15000.00"));
		verify(transactionService).removeById(999L);
	}

	@Test
	@DisplayName("DELETE of non-existent transaction is idempotent and returns SYNCED")
	void testSyncDeleteNonExistent() {
		String clientId = "tx-client-uuid-006";
		doReturn(null).when(transactionService).findByClientId(userId, clientId);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId("op-006")
								.type("DELETE")
								.clientId(clientId)
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals("SYNCED", response.getResults().get(0).getStatus());
	}

	@Test
	@DisplayName("Operation targeting transaction owned by another user returns FAILED")
	void testSyncUnauthorizedOwnership() {
		String clientId = "tx-client-uuid-007";

		Transaction otherUserTx = new Transaction();
		otherUserTx.setId(111L);
		otherUserTx.setUserId(9999L); // Different user!
		otherUserTx.setClientId(clientId);

		doReturn(otherUserTx).when(transactionService).findByClientId(userId, clientId);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId("op-007")
								.type("UPDATE")
								.clientId(clientId)
								.amount(new BigDecimal("100.00"))
								.version(1)
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals("FAILED", response.getResults().get(0).getStatus());
		assertTrue(response.getResults().get(0).getMessage().contains("not belong to user"));
	}

	@Test
	@DisplayName("VOID operation reverses pocket balance and marks status as voided")
	void testSyncVoidOperation() {
		String clientId = "tx-client-uuid-void-001";
		Transaction existing = new Transaction();
		existing.setId(201L);
		existing.setUserId(userId);
		existing.setClientId(clientId);
		existing.setPocketId(pocketId);
		existing.setAmount(new BigDecimal("75000.00"));
		existing.setType("expense");
		existing.setStatus("completed");
		existing.setVersion(1);

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);
		doReturn(true).when(transactionService).updateById(any(Transaction.class));

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId("op-void-001")
								.type("VOID")
								.clientId(clientId)
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals("SYNCED", response.getResults().get(0).getStatus());
		assertEquals("voided", existing.getStatus());
		assertEquals(2, existing.getVersion());
		// Reverse of expense (-75000) is +75000:
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("75000.00"));
	}

	@Test
	@DisplayName("RESTORE operation re-applies pocket balance and marks status as completed")
	void testSyncRestoreOperation() {
		String clientId = "tx-client-uuid-restore-001";
		Transaction existing = new Transaction();
		existing.setId(202L);
		existing.setUserId(userId);
		existing.setClientId(clientId);
		existing.setPocketId(pocketId);
		existing.setAmount(new BigDecimal("75000.00"));
		existing.setType("expense");
		existing.setStatus("voided");
		existing.setVersion(2);

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);
		doReturn(true).when(transactionService).updateById(any(Transaction.class));

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId("op-restore-001")
								.type("RESTORE")
								.clientId(clientId)
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);

		assertNotNull(response);
		assertEquals("SYNCED", response.getResults().get(0).getStatus());
		assertEquals("completed", existing.getStatus());
		assertEquals(3, existing.getVersion());
		// Re-applying expense (75000) is -75000:
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("-75000.00"));
	}

	@Test
	@DisplayName("Conflict classification detects field discrepancies and suggests resolutions")
	void testConflictClassificationFields() {
		String clientId = "tx-client-uuid-conflict-fields";
		Transaction existing = new Transaction();
		existing.setId(303L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId(clientId);
		existing.setAmount(new BigDecimal("40000.00"));
		existing.setType("expense");
		existing.setMerchantName("Server Merchant");
		existing.setVersion(2); // Server version is 2

		doReturn(existing).when(transactionService).findByClientId(userId, clientId);

		TransactionBatchSyncRequest request = TransactionBatchSyncRequest.builder()
				.operations(List.of(
						TransactionSyncOperationDTO.builder()
								.operationId("op-conflict-01")
								.type("UPDATE")
								.clientId(clientId)
								.amount(new BigDecimal("60000.00")) // different amount
								.merchantName("Local Merchant")     // different merchant
								.version(1)                         // client version is 1
								.build()
				))
				.build();

		TransactionBatchSyncResponse response = transactionService.syncBatch(userId, request);
		assertNotNull(response);
		TransactionSyncResultDTO result = response.getResults().get(0);
		assertEquals("CONFLICT", result.getStatus());
		assertEquals("VERSION_MISMATCH", result.getConflictReason());
		assertNotNull(result.getConflictingFields());
		assertTrue(result.getConflictingFields().contains("amount"));
		assertTrue(result.getConflictingFields().contains("merchantName"));
		assertNotNull(result.getAllowedResolutions());
		assertTrue(result.getAllowedResolutions().contains("KEEP_LOCAL"));
		assertTrue(result.getAllowedResolutions().contains("KEEP_SERVER"));
	}

	@Test
	@DisplayName("resolveConflict: KEEP_SERVER returns current server data without mutating balance")
	void testResolveConflict_KeepServer() {
		Transaction existing = new Transaction();
		existing.setId(404L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId("tx-resolve-ks");
		existing.setAmount(new BigDecimal("50000.00"));
		existing.setType("expense");
		existing.setVersion(2);

		doReturn(existing).when(transactionService).getById(404L);

		SyncConflictResolutionRequest req = SyncConflictResolutionRequest.builder()
				.operationId("op-res-1")
				.clientId("tx-resolve-ks")
				.serverTransactionId(404L)
				.resolutionType("KEEP_SERVER")
				.expectedServerVersion(2)
				.build();

		TransactionSyncResultDTO res = transactionService.resolveConflict(userId, req);
		assertEquals("SYNCED", res.getStatus());
		assertEquals("Server version retained", res.getMessage());
		assertEquals(2, res.getServerVersion());
		verify(transactionService, never()).updateById(any());
	}

	@Test
	@DisplayName("resolveConflict: KEEP_LOCAL reverses old balance, applies local amount, increments version")
	void testResolveConflict_KeepLocal() {
		Transaction existing = new Transaction();
		existing.setId(505L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId("tx-resolve-kl");
		existing.setAmount(new BigDecimal("50000.00"));
		existing.setType("expense");
		existing.setStatus("completed");
		existing.setVersion(2);

		doReturn(existing).when(transactionService).getById(505L);
		doReturn(true).when(transactionService).updateById(any(Transaction.class));

		SyncConflictResolutionRequest req = SyncConflictResolutionRequest.builder()
				.operationId("op-res-2")
				.clientId("tx-resolve-kl")
				.serverTransactionId(505L)
				.resolutionType("KEEP_LOCAL")
				.expectedServerVersion(2)
				.localData(TransactionSyncOperationDTO.builder()
						.amount(new BigDecimal("70000.00")) // new amount
						.merchantName("New Local Merchant")
						.build())
				.build();

		TransactionSyncResultDTO res = transactionService.resolveConflict(userId, req);
		assertEquals("SYNCED", res.getStatus());
		assertEquals(3, res.getServerVersion()); // incremented to 3
		assertEquals(new BigDecimal("70000.00"), existing.getAmount());
		// Old expense reversed (+50000), new expense applied (-70000)
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("50000.00"));
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("-70000.00"));
	}

	@Test
	@DisplayName("resolveConflict: STALE_PREVIEW rejects if server version changed after preview")
	void testResolveConflict_StalePreview() {
		Transaction existing = new Transaction();
		existing.setId(606L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId("tx-resolve-stale");
		existing.setVersion(3); // Server is now at 3

		doReturn(existing).when(transactionService).getById(606L);

		SyncConflictResolutionRequest req = SyncConflictResolutionRequest.builder()
				.operationId("op-res-3")
				.clientId("tx-resolve-stale")
				.serverTransactionId(606L)
				.resolutionType("KEEP_LOCAL")
				.expectedServerVersion(2) // Client expected version 2
				.build();

		TransactionSyncResultDTO res = transactionService.resolveConflict(userId, req);
		assertEquals("CONFLICT", res.getStatus());
		assertEquals("STALE_PREVIEW", res.getConflictReason());
		assertEquals(3, res.getServerVersion());
	}
}
