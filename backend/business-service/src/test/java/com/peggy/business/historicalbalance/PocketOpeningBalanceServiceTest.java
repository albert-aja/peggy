package com.peggy.business.historicalbalance;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.historicalbalance.converter.HistoricalBalanceConverter;
import com.peggy.business.historicalbalance.dto.OpeningBalanceDTO;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import com.peggy.business.historicalbalance.mapper.PocketOpeningBalanceMapper;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.impl.PocketOpeningBalanceServiceImpl;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class PocketOpeningBalanceServiceTest {

	@Mock
	private PocketOpeningBalanceMapper mapper;

	@Mock
	private PocketService pocketService;

	@Mock
	private BalanceSnapshotService balanceSnapshotService;

	private final HistoricalBalanceConverter converter = HistoricalBalanceConverter.INSTANCE;
	private PocketOpeningBalanceServiceImpl service;

	private final Long userId = 101L;
	private final Long pocketId = 10L;
	private Pocket pocket;

	@BeforeEach
	void setUp() {
		service = spy(new PocketOpeningBalanceServiceImpl(pocketService, converter, balanceSnapshotService));
		org.springframework.test.util.ReflectionTestUtils.setField(service, "baseMapper", mapper);
		doReturn(mapper).when(service).getBaseMapper();
		doReturn(true).when(service).save(any());
		doReturn(true).when(service).updateById(any());

		pocket = new Pocket();
		pocket.setId(pocketId);
		pocket.setUserId(userId);
		pocket.setName("Bank Account");
		pocket.setType("asset");
		pocket.setCurrency("IDR");
		pocket.setBalance(new BigDecimal("1000000.00"));

		when(pocketService.getById(pocketId)).thenReturn(pocket);
	}

	@Test
	@DisplayName("Initializing new opening balance adjusts current pocket balance and triggers invalidation")
	void testInitializeOpeningBalance() {
		when(mapper.selectOne(any())).thenReturn(null);

		OpeningBalanceDTO input = OpeningBalanceDTO.builder()
				.amount(new BigDecimal("5000000.00"))
				.currency("IDR")
				.effectiveDate(LocalDate.of(2025, 1, 1))
				.notes("Starting balance from Jan 2025")
				.build();

		OpeningBalanceDTO result = service.setOpeningBalance(userId, pocketId, input);

		assertNotNull(result);
		assertEquals(new BigDecimal("5000000.00"), result.getAmount());
		assertEquals(LocalDate.of(2025, 1, 1), result.getEffectiveDate());

		// Verify pocket balance adjustment
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("5000000.00"));
		// Verify snapshot invalidation & rebuild trigger
		verify(balanceSnapshotService).invalidateSnapshots(pocketId, LocalDate.of(2025, 1, 1));
		verify(balanceSnapshotService).triggerRebuild(eq(userId), eq(pocketId), eq(LocalDate.of(2025, 1, 1)), any());
	}

	@Test
	@DisplayName("Correcting opening balance adjusts pocket balance by delta only")
	void testCorrectOpeningBalanceDelta() {
		PocketOpeningBalance existing = new PocketOpeningBalance();
		existing.setId(99L);
		existing.setUserId(userId);
		existing.setPocketId(pocketId);
		existing.setAmount(new BigDecimal("5000000.00"));
		existing.setEffectiveDate(LocalDate.of(2025, 1, 1));

		when(mapper.selectOne(any())).thenReturn(existing);

		// Correct opening balance from 5M to 7M (delta = +2M)
		OpeningBalanceDTO updateInput = OpeningBalanceDTO.builder()
				.amount(new BigDecimal("7000000.00"))
				.currency("IDR")
				.effectiveDate(LocalDate.of(2025, 1, 1))
				.build();

		OpeningBalanceDTO result = service.setOpeningBalance(userId, pocketId, updateInput);

		assertEquals(new BigDecimal("7000000.00"), result.getAmount());
		// Verify adjustment is delta = 2,000,000
		verify(pocketService).adjustBalance(pocketId, new BigDecimal("2000000.00"));
		verify(balanceSnapshotService).invalidateSnapshots(pocketId, LocalDate.of(2025, 1, 1));
	}

	@Test
	@DisplayName("Reject opening balance modification for unowned pocket")
	void testRejectUnownedPocket() {
		OpeningBalanceDTO input = OpeningBalanceDTO.builder()
				.amount(new BigDecimal("1000000.00"))
				.effectiveDate(LocalDate.of(2025, 1, 1))
				.build();

		assertThrows(BusinessException.class, () -> service.setOpeningBalance(999L, pocketId, input));
	}
}
