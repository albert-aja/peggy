package com.peggy.business.historicalbalance;

import com.peggy.business.historicalbalance.controller.PocketHistoricalBalanceController;
import com.peggy.business.historicalbalance.dto.HistoricalBalanceDTO;
import com.peggy.business.historicalbalance.dto.HistoricalCoverageStatus;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import com.peggy.business.historicalbalance.service.HistoricalBalanceService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import java.math.BigDecimal;
import java.time.LocalDate;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(MockitoExtension.class)
class PocketHistoricalBalanceControllerTest {

	private MockMvc mockMvc;

	@Mock
	private HistoricalBalanceService historicalBalanceService;

	@Mock
	private BalanceSnapshotService snapshotService;

	@InjectMocks
	private PocketHistoricalBalanceController controller;

	@BeforeEach
	void setUp() {
		mockMvc = MockMvcBuilders.standaloneSetup(controller).build();
	}

	@Test
	@DisplayName("GET /api/v1/pockets/{pocketId}/balances/historical returns end-of-day balance")
	void testGetHistoricalBalance() throws Exception {
		Long userId = 10L;
		Long pocketId = 1L;
		LocalDate date = LocalDate.of(2025, 6, 30);

		HistoricalBalanceDTO dto = HistoricalBalanceDTO.builder()
				.pocketId(pocketId)
				.pocketName("Cash Pocket")
				.pocketType("asset")
				.date(date)
				.balance(new BigDecimal("12500000.00"))
				.currency("IDR")
				.coverageStatus(HistoricalCoverageStatus.COMPLETE)
				.reconstructionPending(false)
				.build();

		when(historicalBalanceService.getHistoricalBalance(eq(userId), eq(pocketId), eq(date)))
				.thenReturn(dto);

		mockMvc.perform(get("/api/v1/pockets/{pocketId}/balances/historical", pocketId)
						.header("X-User-Id", userId)
						.param("date", "2025-06-30"))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.balance").value(12500000.00))
				.andExpect(jsonPath("$.data.currency").value("IDR"))
				.andExpect(jsonPath("$.data.coverageStatus").value("COMPLETE"))
				.andExpect(jsonPath("$.data.reconstructionPending").value(false));
	}
}
