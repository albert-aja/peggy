package com.peggy.base.modular;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.modular.dto.AppModuleDTO;
import com.peggy.base.modular.dto.ModuleAvailabilityRequest;
import com.peggy.base.modular.entity.AppModule;
import com.peggy.base.modular.entity.UserModulePreference;
import com.peggy.base.modular.mapper.AppModuleMapper;
import com.peggy.base.modular.mapper.UserModulePreferenceMapper;
import com.peggy.base.modular.service.impl.ModularFeatureServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ModularFeatureServiceTest {

	@Mock
	private AppModuleMapper appModuleMapper;

	@Mock
	private UserModulePreferenceMapper userPreferenceMapper;

	@Mock
	private ObjectMapper objectMapper;

	@InjectMocks
	private ModularFeatureServiceImpl modularFeatureService;

	private List<AppModule> mockModules;

	@BeforeEach
	void setUp() {
		mockModules = new ArrayList<>();

		AppModule core = new AppModule();
		core.setId(1L);
		core.setModuleKey("money_management");
		core.setName("Money Management Core");
		core.setIsCore(true);
		core.setDefaultEnabled(true);
		core.setAvailable(true);
		core.setDependenciesJson("[]");
		core.setEstimatedSizeMb(BigDecimal.ZERO);
		mockModules.add(core);

		AppModule news = new AppModule();
		news.setId(2L);
		news.setModuleKey("financial_news");
		news.setName("Financial News");
		news.setIsCore(false);
		news.setDefaultEnabled(false);
		news.setAvailable(true);
		news.setDependenciesJson("[]");
		news.setEstimatedSizeMb(new BigDecimal("1.20"));
		mockModules.add(news);

		AppModule aqua = new AppModule();
		aqua.setId(3L);
		aqua.setModuleKey("aquascape");
		aqua.setName("Virtual Aquascape");
		aqua.setIsCore(false);
		aqua.setDefaultEnabled(false);
		aqua.setAvailable(true);
		aqua.setDependenciesJson("[]");
		aqua.setEstimatedSizeMb(new BigDecimal("18.50"));
		mockModules.add(aqua);
	}

	@Test
	void getModuleCatalog_returnsAllModulesWithCorePermanentlyEnabled() {
		when(appModuleMapper.selectList(any())).thenReturn(mockModules);
		when(userPreferenceMapper.selectList(any())).thenReturn(Collections.emptyList());

		List<AppModuleDTO> catalog = modularFeatureService.getModuleCatalog("user-1", "ANDROID", "1.0.0");

		assertNotNull(catalog);
		assertEquals(3, catalog.size());

		AppModuleDTO coreDto = catalog.stream().filter(m -> "money_management".equals(m.getIdKey())).findFirst().orElse(null);
		assertNotNull(coreDto);
		assertTrue(coreDto.getIsCore());
		assertTrue(coreDto.getAvailable());
		assertTrue(coreDto.getUserEnabled());

		AppModuleDTO newsDto = catalog.stream().filter(m -> "financial_news".equals(m.getIdKey())).findFirst().orElse(null);
		assertNotNull(newsDto);
		assertFalse(newsDto.getIsCore());
		assertFalse(newsDto.getUserEnabled());
	}

	@Test
	void toggleUserModule_rejectsDisablingCoreMoneyManagement() {
		boolean result = modularFeatureService.toggleUserModule("user-1", "money_management", false);
		assertFalse(result, "Core money management must never be disabled");
		verify(userPreferenceMapper, never()).insert(any(UserModulePreference.class));
		verify(userPreferenceMapper, never()).updateById(any(UserModulePreference.class));
	}

	@Test
	void toggleUserModule_allowsTogglingOptionalModule() {
		when(appModuleMapper.selectOne(any())).thenReturn(mockModules.get(1)); // financial_news
		when(userPreferenceMapper.selectOne(any())).thenReturn(null);

		boolean result = modularFeatureService.toggleUserModule("user-1", "financial_news", true);

		assertTrue(result);
		verify(userPreferenceMapper).insert(any(UserModulePreference.class));
	}

	@Test
	void updateModuleAvailability_rejectsModifyingCoreModule() {
		ModuleAvailabilityRequest req = new ModuleAvailabilityRequest(false, "ALL", "1.0.0");
		boolean result = modularFeatureService.updateModuleAvailability("money_management", req);
		assertFalse(result, "Cannot revoke availability of core module");
	}

	@Test
	void updateModuleAvailability_updatesOptionalModule() {
		AppModule aqua = mockModules.get(2);
		when(appModuleMapper.selectOne(any())).thenReturn(aqua);

		ModuleAvailabilityRequest req = new ModuleAvailabilityRequest(false, "BETA_COHORT", "1.2.0");
		boolean result = modularFeatureService.updateModuleAvailability("aquascape", req);

		assertTrue(result);
		assertFalse(aqua.getAvailable());
		assertEquals("BETA_COHORT", aqua.getTargetAudience());
		assertEquals("1.2.0", aqua.getMinAppVersion());
		verify(appModuleMapper).updateById(aqua);
	}
}
