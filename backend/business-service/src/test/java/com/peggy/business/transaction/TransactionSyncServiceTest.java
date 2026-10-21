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
		transactionService = spy(new TransactionServiceImpl(pocketService, transactionConverter));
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
}
