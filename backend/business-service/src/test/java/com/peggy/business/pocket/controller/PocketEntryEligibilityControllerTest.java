package com.peggy.business.pocket.controller;

import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.dto.PocketEntryEligibilityDTO;
import com.peggy.business.pocket.service.PocketEntryEligibilityService;
import com.peggy.business.pocket.service.PocketService;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import java.util.List;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

class PocketEntryEligibilityControllerTest {
	@Test
	void eligibilityRoutesAreFreshScopedAndRequireTransactionContext() throws Exception {
		var pockets = mock(PocketService.class);
		var redis = mock(RedisService.class);
		var eligibility = mock(PocketEntryEligibilityService.class);
		var mvc = MockMvcBuilders.standaloneSetup(
				new PocketController(pockets, PocketConverter.INSTANCE, redis, eligibility)).build();
		PocketEntryEligibilityDTO denied = new PocketEntryEligibilityDTO();
		denied.setReason("CAPABILITY_DENIED");
		when(eligibility.evaluate(2L, 10L, "expense")).thenReturn(denied);
		when(eligibility.listEligible(2L, "expense")).thenReturn(List.of());
		mvc.perform(get("/api/pockets/10/entry-eligibility").header("X-User-Id", 2L).param("type", "expense"))
				.andExpect(status().isOk())
				.andExpect(header().string("Cache-Control", "no-store"))
				.andExpect(jsonPath("$.data.eligible").value(false))
				.andExpect(jsonPath("$.data.pocket").doesNotExist());
		mvc.perform(get("/api/pockets/entry-eligible").header("X-User-Id", 2L).param("type", "expense"))
				.andExpect(status().isOk())
				.andExpect(header().string("Cache-Control", "no-store"))
				.andExpect(jsonPath("$.data").isEmpty());
		mvc.perform(get("/api/pockets/entry-eligible").header("X-User-Id", 2L))
				.andExpect(status().isBadRequest());
		verify(eligibility).evaluate(2L, 10L, "expense");
		verify(eligibility).listEligible(2L, "expense");
		verifyNoInteractions(redis, pockets);
	}
}
