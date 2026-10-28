package com.peggy.base.modular.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.modular.dto.AppModuleDTO;
import com.peggy.base.modular.dto.ModuleAvailabilityRequest;
import com.peggy.base.modular.entity.AppModule;
import com.peggy.base.modular.entity.UserModulePreference;
import com.peggy.base.modular.mapper.AppModuleMapper;
import com.peggy.base.modular.mapper.UserModulePreferenceMapper;
import com.peggy.base.modular.service.ModularFeatureService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class ModularFeatureServiceImpl implements ModularFeatureService {

	private final AppModuleMapper appModuleMapper;
	private final UserModulePreferenceMapper userPreferenceMapper;
	private final ObjectMapper objectMapper;

	@Override
	public List<AppModuleDTO> getModuleCatalog(String userId, String platform, String appVersion) {
		List<AppModule> modules = loadModulesWithFallback();

		Map<String, Boolean> userPrefs = (userId != null && !userId.isBlank())
				? getUserPreferences(userId)
				: Collections.emptyMap();

		return modules.stream().map(m -> {
			boolean isAvailable = Boolean.TRUE.equals(m.getAvailable());
			// Invariant: Core money management is always available and enabled
			if (Boolean.TRUE.equals(m.getIsCore())) {
				isAvailable = true;
			}

			boolean isUserEnabled = userPrefs.containsKey(m.getModuleKey())
					? userPrefs.get(m.getModuleKey())
					: Boolean.TRUE.equals(m.getDefaultEnabled());

			if (Boolean.TRUE.equals(m.getIsCore())) {
				isUserEnabled = true;
			}

			return AppModuleDTO.builder()
					.id(m.getId())
					.idKey(m.getModuleKey())
					.name(m.getName())
					.description(m.getDescription())
					.category(m.getCategory())
					.isCore(m.getIsCore())
					.defaultEnabled(m.getDefaultEnabled())
					.available(isAvailable)
					.userEnabled(isUserEnabled)
					.targetAudience(m.getTargetAudience())
					.minAppVersion(m.getMinAppVersion())
					.clientPlatforms(m.getClientPlatforms())
					.dependencies(parseDependencies(m.getDependenciesJson()))
					.estimatedSizeMb(m.getEstimatedSizeMb())
					.build();
		}).collect(Collectors.toList());
	}

	@Override
	public Map<String, Boolean> getUserPreferences(String userId) {
		if (userId == null || userId.isBlank()) {
			return Collections.emptyMap();
		}

		LambdaQueryWrapper<UserModulePreference> query = new LambdaQueryWrapper<>();
		query.eq(UserModulePreference::getUserId, userId);
		List<UserModulePreference> prefs = userPreferenceMapper.selectList(query);

		Map<String, Boolean> result = new HashMap<>();
		for (UserModulePreference p : prefs) {
			result.put(p.getModuleKey(), Boolean.TRUE.equals(p.getEnabled()));
		}
		// Invariant: Core is always enabled
		result.put("money_management", true);
		return result;
	}

	@Override
	@Transactional
	public boolean toggleUserModule(String userId, String moduleKey, boolean enabled) {
		if (userId == null || userId.isBlank() || moduleKey == null || moduleKey.isBlank()) {
			return false;
		}

		// Invariant: Core money management cannot be disabled
		if ("money_management".equalsIgnoreCase(moduleKey) && !enabled) {
			log.warn("Attempt to disable core money management rejected for user: {}", userId);
			return false;
		}

		// Check if module exists and is core
		LambdaQueryWrapper<AppModule> modQuery = new LambdaQueryWrapper<>();
		modQuery.eq(AppModule::getModuleKey, moduleKey);
		AppModule module = appModuleMapper.selectOne(modQuery);
		if (module != null && Boolean.TRUE.equals(module.getIsCore()) && !enabled) {
			log.warn("Attempt to disable core module {} rejected", moduleKey);
			return false;
		}

		LambdaQueryWrapper<UserModulePreference> prefQuery = new LambdaQueryWrapper<>();
		prefQuery.eq(UserModulePreference::getUserId, userId)
				.eq(UserModulePreference::getModuleKey, moduleKey);
		UserModulePreference existing = userPreferenceMapper.selectOne(prefQuery);

		if (existing != null) {
			existing.setEnabled(enabled);
			existing.setUpdateTime(LocalDateTime.now());
			userPreferenceMapper.updateById(existing);
		} else {
			UserModulePreference newPref = new UserModulePreference();
			newPref.setUserId(userId);
			newPref.setModuleKey(moduleKey);
			newPref.setEnabled(enabled);
			newPref.setCreateTime(LocalDateTime.now());
			newPref.setUpdateTime(LocalDateTime.now());
			userPreferenceMapper.insert(newPref);
		}

		log.info("User {} toggled module {} to enabled={}", userId, moduleKey, enabled);
		return true;
	}

	@Override
	@Transactional
	public boolean updateModuleAvailability(String moduleKey, ModuleAvailabilityRequest request) {
		if (moduleKey == null || moduleKey.isBlank()) {
			return false;
		}

		// Invariant: Core module availability cannot be revoked
		if ("money_management".equalsIgnoreCase(moduleKey)) {
			log.warn("Cannot alter core money management availability");
			return false;
		}

		LambdaQueryWrapper<AppModule> query = new LambdaQueryWrapper<>();
		query.eq(AppModule::getModuleKey, moduleKey);
		AppModule module = appModuleMapper.selectOne(query);

		if (module == null) {
			return false;
		}

		if (request.getAvailable() != null) {
			module.setAvailable(request.getAvailable());
		}
		if (request.getTargetAudience() != null && !request.getTargetAudience().isBlank()) {
			module.setTargetAudience(request.getTargetAudience());
		}
		if (request.getMinAppVersion() != null && !request.getMinAppVersion().isBlank()) {
			module.setMinAppVersion(request.getMinAppVersion());
		}
		module.setUpdateTime(LocalDateTime.now());

		appModuleMapper.updateById(module);
		log.info("Module {} availability updated: available={}, audience={}",
				moduleKey, module.getAvailable(), module.getTargetAudience());
		return true;
	}

	@Override
	public List<AppModuleDTO> getAllModulesForAdmin() {
		List<AppModule> modules = loadModulesWithFallback();

		return modules.stream().map(m -> AppModuleDTO.builder()
				.id(m.getId())
				.idKey(m.getModuleKey())
				.name(m.getName())
				.description(m.getDescription())
				.category(m.getCategory())
				.isCore(m.getIsCore())
				.defaultEnabled(m.getDefaultEnabled())
				.available(m.getAvailable())
				.targetAudience(m.getTargetAudience())
				.minAppVersion(m.getMinAppVersion())
				.clientPlatforms(m.getClientPlatforms())
				.dependencies(parseDependencies(m.getDependenciesJson()))
				.estimatedSizeMb(m.getEstimatedSizeMb())
				.build()
		).collect(Collectors.toList());
	}

	private List<AppModule> loadModulesWithFallback() {
		try {
			List<AppModule> list = appModuleMapper.selectList(new LambdaQueryWrapper<AppModule>()
					.orderByAsc(AppModule::getId));
			if (list != null && !list.isEmpty()) {
				return list;
			}
		} catch (Exception e) {
			log.warn("Could not query app_modules table, using fallback defaults: {}", e.getMessage());
		}
		return createDefaultFallbackModules();
	}

	private List<AppModule> createDefaultFallbackModules() {
		List<AppModule> defaults = new ArrayList<>();

		defaults.add(createModule(1L, "money_management", "Money Management Core",
				"Essential ledger management, pocket accounting, categorized budgeting, and financial balance integrity.",
				"CORE_FINANCE", true, true, true, BigDecimal.ZERO));

		defaults.add(createModule(2L, "financial_news", "Financial News & Macro Pulse",
				"Curated macroeconomic insights, central bank interest rate decisions, inflation indices, and market sentiment digests.",
				"INTELLIGENCE", false, false, true, new BigDecimal("1.20")));

		defaults.add(createModule(3L, "financial_intelligence", "Financial Intelligence & FX",
				"Multi-currency live exchange rates, historical trend charts, daily staples commodity trackers, and crypto assets.",
				"INTELLIGENCE", false, false, true, new BigDecimal("2.50")));

		defaults.add(createModule(4L, "financial_learning", "Financial Learning & Encyclopedia",
				"Interactive economic learning journeys, practical personal finance quizzes, and encyclopedic term definitions.",
				"EDUCATION", false, false, true, new BigDecimal("8.00")));

		defaults.add(createModule(5L, "aquascape", "Virtual Aquascape Simulation",
				"Interactive aquatic ecosystem simulator powered by Flame engine, featuring fish progression and tank customization.",
				"GAMIFICATION", false, false, true, new BigDecimal("18.50")));

		return defaults;
	}

	private AppModule createModule(Long id, String key, String name, String desc, String cat,
								   boolean isCore, boolean defaultEnabled, boolean available, BigDecimal size) {
		AppModule m = new AppModule();
		m.setId(id);
		m.setModuleKey(key);
		m.setName(name);
		m.setDescription(desc);
		m.setCategory(cat);
		m.setIsCore(isCore);
		m.setDefaultEnabled(defaultEnabled);
		m.setAvailable(available);
		m.setTargetAudience("ALL");
		m.setMinAppVersion("1.0.0");
		m.setClientPlatforms("ALL");
		m.setDependenciesJson("[]");
		m.setEstimatedSizeMb(size);
		return m;
	}

	private List<String> parseDependencies(String json) {
		if (json == null || json.isBlank() || "[]".equals(json.trim())) {
			return Collections.emptyList();
		}
		try {
			return objectMapper.readValue(json, new TypeReference<List<String>>() {});
		} catch (Exception e) {
			return Collections.emptyList();
		}
	}
}
