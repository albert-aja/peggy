package com.peggy.business.sync;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.sync.dto.BulkBatchSyncRequest;
import com.peggy.business.sync.dto.BulkBatchSyncResponse;
import com.peggy.business.sync.dto.BulkSyncOperationDTO;
import com.peggy.business.sync.dto.BulkSyncResultDTO;
import com.peggy.business.sync.service.impl.BulkSyncBatchServiceImpl;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.mapper.TransactionMapper;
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
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class BulkSyncBatchServiceTest {

	@Mock
	private TransactionMapper transactionMapper;

	@Mock
	private PocketService pocketService;

	@Mock
	private RedisService redisService;

	@Mock
	private BalanceSnapshotService balanceSnapshotService;

	private TransactionConverter transactionConverter = TransactionConverter.INSTANCE;

	private BulkSyncBatchServiceImpl bulkSyncBatchService;

	private final Long userId = 200L;
	private final Long pocketId = 10L;

	@BeforeEach
	void setUp() {
		bulkSyncBatchService = new BulkSyncBatchServiceImpl(
				transactionMapper,
				pocketService,
				transactionConverter,
				redisService,
				com.peggy.business.pocket.PocketEligibilityTestSupport.owners(pocketService),
				balanceSnapshotService
		);

		when(redisService.acquireLock(anyString(), anyString(), anyLong())).thenReturn(true);
		when(redisService.releaseLock(anyString(), anyString())).thenReturn(true);

		Pocket mockPocket = new Pocket();
		mockPocket.setId(pocketId);
		mockPocket.setUserId(userId);
		mockPocket.setBalance(new BigDecimal("500000.00"));

		when(pocketService.listByUserId(userId)).thenReturn(List.of(mockPocket));
		when(pocketService.getById(pocketId)).thenReturn(mockPocket);
	}

	@Test
	@DisplayName("Ingests batch of CREATE operations, aggregations pocket deltas in 1 update, and returns SYNCED")
	void testBatchCreateAggregatedBalances() {
		when(transactionMapper.selectList(any())).thenReturn(Collections.emptyList());

		doAnswer(invocation -> {
			Transaction tx = invocation.getArgument(0);
			tx.setId(1001L);
			return 1;
		}).when(transactionMapper).insert(any(Transaction.class));

		BulkBatchSyncRequest request = BulkBatchSyncRequest.builder()
				.batchId("batch-tx-agg")
				.operations(List.of(
						// +100,000 Income
						BulkSyncOperationDTO.builder()
								.operationId("op-1")
								.type("CREATE")
								.clientId("client-uuid-1")
								.pocketId(pocketId)
								.amount(new BigDecimal("100000.00"))
								.transactionType("income")
								.transactionTime(LocalDateTime.now())
								.version(1)
								.build(),
						// -40,000 Expense
						BulkSyncOperationDTO.builder()
								.operationId("op-2")
								.type("CREATE")
								.clientId("client-uuid-2")
								.pocketId(pocketId)
								.amount(new BigDecimal("40000.00"))
								.transactionType("expense")
								.transactionTime(LocalDateTime.now())
								.version(1)
								.build()
				))
				.build();

		BulkBatchSyncResponse response = bulkSyncBatchService.processBatch(userId, request);

		assertNotNull(response);
		assertEquals("batch-tx-agg", response.getBatchId());
		assertEquals(2, response.getTotalOperations());
		assertEquals(2, response.getSyncedCount());
		assertEquals(0, response.getFailedCount());
		assertEquals(0, response.getConflictCount());
		assertEquals(0, response.getDuplicateCount());
		assertNotNull(response.getProcessingTimeMs());

		// Verify pocket balance adjusted ONCE with net delta of +60,000 (100,000 - 40,000)
		verify(pocketService, times(1)).adjustBalance(pocketId, new BigDecimal("60000.00"));

		// Verify single cache eviction
		verify(redisService, times(1)).evictUserPocketsCache(userId);
	}

	@Test
	@DisplayName("Idempotent deduplication: duplicate clientId is flagged DUPLICATE without re-inserting")
	void testDuplicateClientIdIdempotency() {
		Transaction existing = new Transaction();
		existing.setId(901L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId("client-uuid-existing");
		existing.setAmount(new BigDecimal("50000.00"));
		existing.setType("expense");
		existing.setVersion(1);

		when(transactionMapper.selectList(any())).thenReturn(List.of(existing));

		BulkBatchSyncRequest request = BulkBatchSyncRequest.builder()
				.operations(List.of(
						BulkSyncOperationDTO.builder()
								.operationId("op-dup")
								.type("CREATE")
								.clientId("client-uuid-existing")
								.pocketId(pocketId)
								.amount(new BigDecimal("50000.00"))
								.transactionType("expense")
								.version(1)
								.build()
				))
				.build();

		BulkBatchSyncResponse response = bulkSyncBatchService.processBatch(userId, request);

		assertEquals(1, response.getDuplicateCount());
		assertEquals(0, response.getSyncedCount());
		assertEquals("DUPLICATE", response.getResults().get(0).getStatus());
		assertEquals(901L, response.getResults().get(0).getServerTransactionId());

		// Verify no insert or balance adjustment was made
		verify(transactionMapper, never()).insert(any(Transaction.class));
		verify(pocketService, never()).adjustBalance(anyLong(), any());
	}

	@Test
	@DisplayName("Version conflict on UPDATE returns CONFLICT with diff and allowed resolution strategies")
	void testVersionConflictUpdate() {
		Transaction existing = new Transaction();
		existing.setId(902L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setClientId("client-uuid-conflict");
		existing.setAmount(new BigDecimal("100000.00"));
		existing.setType("expense");
		existing.setVersion(3); // Server version is 3

		when(transactionMapper.selectList(any())).thenReturn(List.of(existing));

		BulkBatchSyncRequest request = BulkBatchSyncRequest.builder()
				.operations(List.of(
						BulkSyncOperationDTO.builder()
								.operationId("op-conflict")
								.type("UPDATE")
								.clientId("client-uuid-conflict")
								.serverTransactionId(902L)
								.pocketId(pocketId)
								.amount(new BigDecimal("150000.00"))
								.transactionType("expense")
								.version(1) // Client is at version 1 (Stale!)
								.build()
				))
				.build();

		BulkBatchSyncResponse response = bulkSyncBatchService.processBatch(userId, request);

		assertEquals(1, response.getConflictCount());
		BulkSyncResultDTO result = response.getResults().get(0);
		assertEquals("CONFLICT", result.getStatus());
		assertEquals("VERSION_MISMATCH", result.getConflictReason());
		assertEquals(3, result.getServerVersion());
		assertTrue(result.getConflictingFields().contains("amount"));
		assertTrue(result.getAllowedResolutions().contains("KEEP_LOCAL"));
		assertTrue(result.getAllowedResolutions().contains("KEEP_SERVER"));

		verify(transactionMapper, never()).updateById(any(Transaction.class));
	}

	@Test
	@DisplayName("Atomic mode rollback: throws BusinessException when failure occurs in atomic batch")
	void testAtomicBatchRollback() {
		when(transactionMapper.selectList(any())).thenReturn(Collections.emptyList());

		BulkBatchSyncRequest request = BulkBatchSyncRequest.builder()
				.atomic(true)
				.operations(List.of(
						BulkSyncOperationDTO.builder()
								.operationId("op-bad")
								.type("UPDATE")
								.clientId("unknown-client-id")
								.pocketId(pocketId)
								.version(1)
								.build()
				))
				.build();

		BusinessException ex = assertThrows(BusinessException.class, () ->
				bulkSyncBatchService.processBatch(userId, request));

		assertEquals("ATOMIC_BATCH_FAILED", ex.getCode());
	}

	@Test
	void unauthorizedTargetDoesNotReverseSourceBalanceInNonAtomicBatch() {
		Transaction existing = new Transaction();
		existing.setId(903L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setType("expense");
		existing.setStatus("completed");
		existing.setAmount(BigDecimal.TEN);
		when(transactionMapper.selectList(any())).thenReturn(List.of(existing));
		var op = BulkSyncOperationDTO.builder().operationId("denied-update").type("UPDATE")
				.serverTransactionId(903L).pocketId(99L).amount(BigDecimal.ONE).build();
		var response = bulkSyncBatchService.processBatch(userId,
				BulkBatchSyncRequest.builder().operations(List.of(op)).build());
		assertEquals("FAILED", response.getResults().get(0).getStatus());
		assertEquals(pocketId, existing.getPocketId());
		assertEquals(BigDecimal.TEN, existing.getAmount());
		verify(pocketService, never()).adjustBalance(anyLong(), any());
		verify(transactionMapper, never()).updateById(any(Transaction.class));
	}

	@Test
	void sharedPocketCreateUsesEligibilityRatherThanOwnerList() {
		var eligibility = mock(com.peggy.business.pocket.service.PocketEntryEligibilityService.class);
		var service = new BulkSyncBatchServiceImpl(transactionMapper, pocketService, transactionConverter,
				redisService, eligibility, balanceSnapshotService);
		var op = BulkSyncOperationDTO.builder().operationId("shared-create").type("CREATE").pocketId(99L)
				.transactionType("expense").amount(BigDecimal.TEN).build();
		var response = service.processBatch(userId,
				BulkBatchSyncRequest.builder().operations(List.of(op)).build());
		assertEquals("SYNCED", response.getResults().get(0).getStatus());
		verify(eligibility).requireEligible(userId, 99L, "expense");
		verify(pocketService).adjustBalance(99L, BigDecimal.TEN.negate());
	}
}
