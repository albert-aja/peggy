package com.peggy.business.pocket.service;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.business.pocketcollab.mapper.PocketRoleMapper;
import com.peggy.business.pocketcollab.capability.entity.PocketUserDeniedCapability;
import com.peggy.business.pocketcollab.capability.mapper.PocketUserDeniedCapabilityMapper;
import com.peggy.business.pocketcollab.approval.entity.PocketApprovalConfig;
import com.peggy.business.pocketcollab.approval.mapper.PocketApprovalConfigMapper;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.dto.TransactionSyncOperationDTO;
import com.peggy.business.transaction.dto.TransactionBatchSyncRequest;
import com.peggy.business.transaction.service.impl.TransactionServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import java.math.BigDecimal;
import java.util.List;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class PocketEntryEligibilityServiceTest {
	@Mock PocketService pockets;
	@Mock PocketUserMapper members;
	@Mock PocketRoleMapper roles;
	@Mock PocketUserDeniedCapabilityMapper denials;
	@Mock PocketApprovalConfigMapper approvals;
	@Mock LiveRoleCapabilities grants;
	PocketEntryEligibilityService service;
	Pocket pocket;
	PocketRole role;

	@BeforeEach
	void setup() {
		service = new PocketEntryEligibilityService(pockets, PocketConverter.INSTANCE,
				members, roles, denials, approvals, grants);
		pocket = new Pocket();
		pocket.setId(10L);
		pocket.setUserId(1L);
		pocket.setName("Shared account");
		pocket.setType("bank");
		pocket.setCurrency("IDR");
		when(pockets.getById(10L)).thenReturn(pocket);
		role = new PocketRole();
		role.setId(20L);
		role.setPocketId(10L);
		role.setTemplateId(30L);
		role.setName("Custom role");
		when(roles.selectById(20L)).thenReturn(role);
	}

	void member() {
		PocketUser member = new PocketUser();
		member.setUserId(2L);
		member.setPocketId(10L);
		member.setRoleId(20L);
		when(members.selectList(any())).thenReturn(List.of(member));
		when(grants.getGrantedCapabilities(30L)).thenReturn(List.of("transactions:write"));
	}

	@ParameterizedTest
	@ValueSource(strings = {"income", "expense", "transfer"})
	void ownerRetainsEntryAccess(String type) {
		assertTrue(service.evaluate(1L, 10L, type).isEligible());
		verifyNoInteractions(grants);
	}

	@Test
	void explicitGrantAllowsCustomNamedCollaboratorAndReturnsAuthorizedData() {
		member();
		var decision = service.evaluate(2L, 10L, "expense");
		assertTrue(decision.isEligible());
		assertTrue(decision.isCapabilityGranted());
		assertEquals(20L, decision.getRoleId());
		assertEquals("Custom role", decision.getRoleName());
		assertTrue(decision.getPocket().isShared());
		assertEquals("IDR", decision.getPocket().getCurrency());
	}

	@Test
	void roleNamesNeverImplyWritePermission() {
		member();
		role.setName("SUPER_ADMIN");
		when(grants.getGrantedCapabilities(30L)).thenReturn(List.of("transactions:read"));
		var decision = service.evaluate(2L, 10L, "expense");
		assertFalse(decision.isEligible());
		assertNull(decision.getPocket());
	}

	@Test
	void denyOverrideWinsIncludingForOwner() {
		member();
		PocketUserDeniedCapability denied = new PocketUserDeniedCapability();
		denied.setCapability("transactions:write");
		when(denials.selectList(any())).thenReturn(List.of(denied));
		assertEquals("CAPABILITY_DENIED", service.evaluate(2L, 10L, "expense").getReason());
		assertFalse(service.evaluate(1L, 10L, "expense").isEligible());
	}

	@Test
	void revocationIsRecheckedAndNeverFallsBackToPreviousDecision() {
		member();
		assertTrue(service.evaluate(2L, 10L, "expense").isEligible());
		when(members.selectList(any())).thenReturn(List.of());
		assertFalse(service.evaluate(2L, 10L, "expense").isEligible());
		verify(grants, times(1)).getGrantedCapabilities(30L);
	}

	@Test
	void grantRevocationIsRechecked() {
		member();
		assertTrue(service.evaluate(2L, 10L, "expense").isEligible());
		when(grants.getGrantedCapabilities(30L)).thenReturn(List.of());
		assertFalse(service.evaluate(2L, 10L, "expense").isEligible());
	}

	@Test
	void unknownOrCrossPocketRoleFailsClosed() {
		member();
		when(roles.selectById(20L)).thenReturn(null);
		assertFalse(service.evaluate(2L, 10L, "expense").isEligible());
		when(roles.selectById(20L)).thenReturn(role);
		role.setPocketId(99L);
		assertFalse(service.evaluate(2L, 10L, "expense").isEligible());
	}

	@Test
	void unknownTemplateOrUnavailableRpcFailsClosed() {
		member();
		role.setTemplateId(null);
		assertFalse(service.evaluate(2L, 10L, "expense").isEligible());
		role.setTemplateId(30L);
		when(grants.getGrantedCapabilities(30L)).thenThrow(new IllegalStateException("offline"));
		assertEquals("CAPABILITIES_UNAVAILABLE", service.evaluate(2L, 10L, "expense").getReason());
	}

	@Test
	void approvalRequiredDoesNotExecuteWithoutApprovalPipeline() {
		member();
		PocketApprovalConfig config = new PocketApprovalConfig();
		config.setActionType("transaction_create");
		config.setRequiredApprovals(1);
		when(approvals.selectList(any())).thenReturn(List.of(config));
		assertEquals("APPROVAL_REQUIRED", service.evaluate(2L, 10L, "expense").getReason());
		assertFalse(service.evaluate(1L, 10L, "expense").isEligible());
	}

	@Test
	void unknownUserPocketAndTransactionTypeDoNotAuthorize() {
		assertFalse(service.evaluate(2L, 10L, "expense").isEligible());
		assertFalse(service.evaluate(1L, 99L, "expense").isEligible());
		assertFalse(service.evaluate(1L, 10L, "unknown").isEligible());
		assertFalse(service.evaluate(1L, 10L, null).isEligible());
		assertThrows(BusinessException.class, () -> service.requireEligible(1L, null, "expense"));
	}

	@Test
	void eligibleListIncludesSharedButNotReadOnlyChoices() {
		member();
		when(pockets.listByUserId(2L)).thenReturn(List.of());
		assertEquals(10L, service.listEligible(2L, "expense").get(0).getPocket().getId());
		when(grants.getGrantedCapabilities(30L)).thenReturn(List.of("transactions:read"));
		assertTrue(service.listEligible(2L, "expense").isEmpty());
	}

	@Test
	void financialCreateUsesSameLiveDecisionBeforeSavingOrAdjusting() {
		member();
		var transactions = spy(new TransactionServiceImpl(pockets, TransactionConverter.INSTANCE, service));
		doReturn(true).when(transactions).save(any(Transaction.class));
		Transaction tx = new Transaction();
		tx.setPocketId(10L);
		tx.setType("expense");
		tx.setAmount(BigDecimal.TEN);
		transactions.createTransaction(2L, tx);
		verify(pockets).adjustBalance(10L, BigDecimal.TEN.negate());

		when(grants.getGrantedCapabilities(30L)).thenReturn(List.of());
		assertThrows(BusinessException.class, () -> transactions.createTransaction(2L, tx));
		verify(transactions, times(1)).save(any(Transaction.class));
		verify(pockets, times(1)).adjustBalance(anyLong(), any());
	}

	@Test
	void revokedAccessBlocksEveryMutationBeforeBalanceEffects() {
		member();
		when(grants.getGrantedCapabilities(30L)).thenReturn(List.of());
		var transactions = spy(new TransactionServiceImpl(pockets, TransactionConverter.INSTANCE, service));
		Transaction existing = new Transaction();
		existing.setId(50L);
		existing.setUserId(2L);
		existing.setPocketId(10L);
		existing.setType("expense");
		existing.setAmount(BigDecimal.TEN);
		existing.setStatus("completed");
		doReturn(existing).when(transactions).getById(50L);
		assertThrows(BusinessException.class, () -> transactions.updateTransaction(2L, 50L, existing));
		assertThrows(BusinessException.class, () -> transactions.deleteTransaction(2L, 50L));
		assertThrows(BusinessException.class, () -> transactions.voidTransaction(2L, 50L, "void"));
		assertThrows(BusinessException.class, () -> transactions.restoreTransaction(2L, 50L, "restore"));
		for (String type : List.of("UPDATE", "DELETE", "VOID", "RESTORE")) {
			var operation = TransactionSyncOperationDTO.builder()
					.type(type).serverTransactionId(50L).build();
			var response = transactions.syncBatch(2L,
					TransactionBatchSyncRequest.builder().operations(List.of(operation)).build());
			assertEquals("FAILED", response.getResults().get(0).getStatus(), type);
		}
		verify(pockets, never()).adjustBalance(anyLong(), any());
		assertEquals("completed", existing.getStatus());
	}
}
