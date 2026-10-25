package com.peggy.base.featureflag.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.featureflag.dto.*;
import com.peggy.base.featureflag.entity.FeatureFlag;
import com.peggy.base.featureflag.entity.FeatureFlagAuditLog;
import com.peggy.base.featureflag.mapper.FeatureFlagAuditLogMapper;
import com.peggy.base.featureflag.mapper.FeatureFlagMapper;
import com.peggy.base.featureflag.service.FeatureFlagService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class FeatureFlagServiceImpl implements FeatureFlagService {

	private final FeatureFlagMapper featureFlagMapper;
	private final FeatureFlagAuditLogMapper auditLogMapper;
	private final ObjectMapper objectMapper;

	@Override
	public List<FeatureFlagDTO> listAllFlags(String category, String search) {
		LambdaQueryWrapper<FeatureFlag> query = new LambdaQueryWrapper<>();
		if (category != null && !category.isBlank() && !"ALL".equalsIgnoreCase(category)) {
			query.eq(FeatureFlag::getCategory, category.toUpperCase());
		}
		if (search != null && !search.isBlank()) {
			String kw = search.trim();
			query.and(q -> q.like(FeatureFlag::getKey, kw)
					.or().like(FeatureFlag::getName, kw)
					.or().like(FeatureFlag::getDescription, kw));
		}
		query.orderByAsc(FeatureFlag::getId);
		return featureFlagMapper.selectList(query).stream()
				.map(this::toDto)
				.collect(Collectors.toList());
	}

	@Override
	public FeatureFlagDTO getFlagById(Long id) {
		FeatureFlag flag = featureFlagMapper.selectById(id);
		return flag == null ? null : toDto(flag);
	}

	@Override
	public FeatureFlagDTO getFlagByKey(String key) {
		LambdaQueryWrapper<FeatureFlag> query = new LambdaQueryWrapper<>();
		query.eq(FeatureFlag::getKey, key);
		FeatureFlag flag = featureFlagMapper.selectOne(query);
		return flag == null ? null : toDto(flag);
	}

	@Override
	@Transactional
	public FeatureFlagDTO createFlag(FeatureFlagCreateRequest request, String adminUser) {
		FeatureFlag existing = featureFlagMapper.selectOne(new LambdaQueryWrapper<FeatureFlag>()
				.eq(FeatureFlag::getKey, request.getKey()));
		if (existing != null) {
			throw new IllegalArgumentException("Feature flag key already exists: " + request.getKey());
		}

		FeatureFlag flag = new FeatureFlag();
		flag.setKey(request.getKey().trim().toLowerCase());
		flag.setName(request.getName().trim());
		flag.setDescription(request.getDescription());
		flag.setCategory(request.getCategory() == null ? "CORE_LEDGER" : request.getCategory().toUpperCase());
		flag.setEnabled(request.getEnabled() == null || request.getEnabled());
		flag.setRolloutPercentage(request.getRolloutPercentage() == null ? 100 : request.getRolloutPercentage());
		flag.setTargetAudience(request.getTargetAudience() == null ? "ALL" : request.getTargetAudience().toUpperCase());
		flag.setCustomUserIds(request.getCustomUserIds());
		flag.setMinAppVersion(request.getMinAppVersion() == null ? "1.0.0" : request.getMinAppVersion().trim());
		flag.setClientPlatforms(request.getClientPlatforms() == null ? "ALL" : request.getClientPlatforms().toUpperCase());
		flag.setPayloadJson(sanitizeJson(request.getPayloadJson()));
		flag.setIsSticky(request.getIsSticky() == null || request.getIsSticky());

		featureFlagMapper.insert(flag);

		recordAuditLog(flag.getKey(), "CREATE_FLAG", adminUser, null, flag.getKey(), "Initial creation");
		return toDto(flag);
	}

	@Override
	@Transactional
	public FeatureFlagDTO updateFlag(Long id, FeatureFlagUpdateRequest request, String adminUser) {
		FeatureFlag flag = featureFlagMapper.selectById(id);
		if (flag == null) {
			throw new NoSuchElementException("Feature flag not found with id: " + id);
		}

		String oldVal = String.format("enabled=%s, rollout=%d%%, version=%s", flag.getEnabled(), flag.getRolloutPercentage(), flag.getMinAppVersion());

		if (request.getName() != null) flag.setName(request.getName().trim());
		if (request.getDescription() != null) flag.setDescription(request.getDescription());
		if (request.getCategory() != null) flag.setCategory(request.getCategory().toUpperCase());
		if (request.getEnabled() != null) flag.setEnabled(request.getEnabled());
		if (request.getRolloutPercentage() != null) flag.setRolloutPercentage(request.getRolloutPercentage());
		if (request.getTargetAudience() != null) flag.setTargetAudience(request.getTargetAudience().toUpperCase());
		if (request.getCustomUserIds() != null) flag.setCustomUserIds(request.getCustomUserIds());
		if (request.getMinAppVersion() != null) flag.setMinAppVersion(request.getMinAppVersion().trim());
		if (request.getClientPlatforms() != null) flag.setClientPlatforms(request.getClientPlatforms().toUpperCase());
		if (request.getPayloadJson() != null) flag.setPayloadJson(sanitizeJson(request.getPayloadJson()));
		if (request.getIsSticky() != null) flag.setIsSticky(request.getIsSticky());

		featureFlagMapper.updateById(flag);

		String newVal = String.format("enabled=%s, rollout=%d%%, version=%s", flag.getEnabled(), flag.getRolloutPercentage(), flag.getMinAppVersion());
		recordAuditLog(flag.getKey(), "UPDATE_CONFIG", adminUser, oldVal, newVal, request.getReason() == null ? "Manual update" : request.getReason());

		return toDto(flag);
	}

	@Override
	@Transactional
	public FeatureFlagDTO toggleFlag(Long id, FeatureFlagToggleRequest request, String adminUser) {
		FeatureFlag flag = featureFlagMapper.selectById(id);
		if (flag == null) {
			throw new NoSuchElementException("Feature flag not found with id: " + id);
		}

		boolean newStatus = request.getEnabled() != null ? request.getEnabled() : !flag.getEnabled();
		boolean oldStatus = flag.getEnabled();
		flag.setEnabled(newStatus);
		featureFlagMapper.updateById(flag);

		recordAuditLog(flag.getKey(), "TOGGLE_STATUS", adminUser, String.valueOf(oldStatus), String.valueOf(newStatus),
				request.getReason() != null ? request.getReason() : (newStatus ? "Activated via Kill-Switch" : "Disabled via Kill-Switch"));

		return toDto(flag);
	}

	@Override
	@Transactional
	public FeatureFlagDTO updateRollout(Long id, FeatureFlagRolloutRequest request, String adminUser) {
		FeatureFlag flag = featureFlagMapper.selectById(id);
		if (flag == null) {
			throw new NoSuchElementException("Feature flag not found with id: " + id);
		}

		int oldVal = flag.getRolloutPercentage();
		int newVal = request.getRolloutPercentage();
		flag.setRolloutPercentage(newVal);
		featureFlagMapper.updateById(flag);

		recordAuditLog(flag.getKey(), "CHANGE_ROLLOUT", adminUser, oldVal + "%", newVal + "%",
				request.getReason() != null ? request.getReason() : "Rollout adjusted to " + newVal + "%");

		return toDto(flag);
	}

	@Override
	@Transactional
	public boolean deleteFlag(Long id, String adminUser) {
		FeatureFlag flag = featureFlagMapper.selectById(id);
		if (flag == null) {
			return false;
		}
		featureFlagMapper.deleteById(id);
		recordAuditLog(flag.getKey(), "DELETE_FLAG", adminUser, flag.getKey(), null, "Feature flag deleted");
		return true;
	}

	@Override
	@Transactional
	public Map<String, Object> seedDefaultsIfEmpty() {
		List<FeatureFlag> existing = featureFlagMapper.selectList(new LambdaQueryWrapper<>());
		Set<String> existingKeys = existing.stream().map(FeatureFlag::getKey).collect(Collectors.toSet());

		List<FeatureFlag> seeds = new ArrayList<>();

		if (!existingKeys.contains("ocr_receipt_parsing")) {
			FeatureFlag ocr = new FeatureFlag();
			ocr.setKey("ocr_receipt_parsing");
			ocr.setName("OCR Receipt Parsing & Itemizer");
			ocr.setDescription("Instant receipt camera snapshot OCR with heuristic merchant, nominal, and category classification.");
			ocr.setCategory("AI_ML");
			ocr.setEnabled(true);
			ocr.setRolloutPercentage(100);
			ocr.setTargetAudience("ALL");
			ocr.setMinAppVersion("1.0.0");
			ocr.setClientPlatforms("ALL");
			ocr.setPayloadJson("{\"ocr_engine\":\"gemini_vision_and_regex\",\"max_image_mb\":5,\"auto_categorize\":true,\"confidence_threshold\":0.75}");
			ocr.setIsSticky(true);
			seeds.add(ocr);
		}

		if (!existingKeys.contains("gemini_copilot")) {
			FeatureFlag copilot = new FeatureFlag();
			copilot.setKey("gemini_copilot");
			copilot.setName("Gemini Conversational AI Copilot");
			copilot.setDescription("Natural language financial advisor, contextual budget diagnostics, and query answering powered by Google Gemini 2.0.");
			copilot.setCategory("AI_ML");
			copilot.setEnabled(true);
			copilot.setRolloutPercentage(100);
			copilot.setTargetAudience("ALL");
			copilot.setMinAppVersion("1.0.0");
			copilot.setClientPlatforms("ALL");
			copilot.setPayloadJson("{\"model\":\"gemini-2.0-flash\",\"free_quota_per_month\":500,\"temperature\":0.4,\"streaming_enabled\":true}");
			copilot.setIsSticky(true);
			seeds.add(copilot);
		}

		if (!existingKeys.contains("live_crypto_tickers")) {
			FeatureFlag crypto = new FeatureFlag();
			crypto.setKey("live_crypto_tickers");
			crypto.setName("Live Crypto & Commodity Market Tickers");
			crypto.setDescription("Real-time streaming ticker cards displaying market rates for Bitcoin, Ethereum, and daily staples (Sembako/BBM).");
			crypto.setCategory("MARKET_DATA");
			crypto.setEnabled(true);
			crypto.setRolloutPercentage(100);
			crypto.setTargetAudience("ALL");
			crypto.setMinAppVersion("1.0.0");
			crypto.setClientPlatforms("ALL");
			crypto.setPayloadJson("{\"supported_assets\":[\"BTC\",\"ETH\",\"SOL\",\"PERTALITE\",\"BERAS_PREMIUM\"],\"refresh_interval_seconds\":60,\"source\":\"multi_provider_aggregator\"}");
			crypto.setIsSticky(true);
			seeds.add(crypto);
		}

		if (!existingKeys.contains("smart_affordability_sim")) {
			FeatureFlag sim = new FeatureFlag();
			sim.setKey("smart_affordability_sim");
			sim.setName("Smart Safe-to-Spend Affordability Simulator");
			sim.setDescription("Real-time forward-looking affordability simulator assessing ledger safety cushions before discretionary purchases.");
			sim.setCategory("CORE_LEDGER");
			sim.setEnabled(true);
			sim.setRolloutPercentage(100);
			sim.setTargetAudience("ALL");
			sim.setMinAppVersion("1.0.0");
			sim.setClientPlatforms("ALL");
			sim.setPayloadJson("{\"safety_margin_percentage\":15.0,\"lookahead_days\":30,\"include_recurring_obligations\":true}");
			sim.setIsSticky(true);
			seeds.add(sim);
		}

		if (!existingKeys.contains("qris_dynamic_debt_min")) {
			FeatureFlag qris = new FeatureFlag();
			qris.setKey("qris_dynamic_debt_min");
			qris.setName("Dynamic QRIS 2.0 & Greedy Debt Minimizer");
			qris.setDescription("Automated bill-splitting settlement graph optimizer minimizing total inter-member transaction hops.");
			qris.setCategory("UX_EXPERIMENT");
			qris.setEnabled(true);
			qris.setRolloutPercentage(50);
			qris.setTargetAudience("BETA_COHORT");
			qris.setMinAppVersion("1.1.0");
			qris.setClientPlatforms("ALL");
			qris.setPayloadJson("{\"algorithm\":\"greedy_bipartite_settlement\",\"snap_standard\":\"v2.0\",\"qr_resolution_dpi\":300}");
			qris.setIsSticky(true);
			seeds.add(qris);
		}

		for (FeatureFlag seed : seeds) {
			featureFlagMapper.insert(seed);
			recordAuditLog(seed.getKey(), "CREATE_FLAG", "system", null, seed.getKey(), "Default baseline feature flag seeded");
		}

		Map<String, Object> res = new HashMap<>();
		res.put("seededCount", seeds.size());
		res.put("totalFlags", featureFlagMapper.selectCount(new LambdaQueryWrapper<>()));
		return res;
	}

	@Override
	public FeatureFlagSimulationResult simulate(FeatureFlagSimulationRequest request) {
		List<FeatureFlag> flags = featureFlagMapper.selectList(new LambdaQueryWrapper<FeatureFlag>().orderByAsc(FeatureFlag::getId));
		List<FeatureFlagSimulationResult.FlagEvaluationDetail> details = new ArrayList<>();

		int enabledCount = 0;
		int disabledCount = 0;

		for (FeatureFlag flag : flags) {
			EvaluationDecision decision = evaluateSingleFlag(flag, request.getUserId(), request.getClientPlatform(), request.getAppVersion(),
					request.getIsProUser(), request.getIsInternalTester());

			Map<String, Object> payloadMap = parseJsonToMap(flag.getPayloadJson());

			if (decision.isActive()) {
				enabledCount++;
			} else {
				disabledCount++;
			}

			details.add(FeatureFlagSimulationResult.FlagEvaluationDetail.builder()
					.flagKey(flag.getKey())
					.flagName(flag.getName())
					.category(flag.getCategory())
					.enabled(decision.isActive())
					.rolloutPercentage(flag.getRolloutPercentage())
					.calculatedCohortBucket(decision.getCohortBucket())
					.withinRolloutBucket(decision.isWithinRollout())
					.decisionReason(decision.getReason())
					.payload(payloadMap)
					.build());
		}

		return FeatureFlagSimulationResult.builder()
				.userId(request.getUserId())
				.clientPlatform(request.getClientPlatform())
				.appVersion(request.getAppVersion())
				.totalFlagsEvaluated(flags.size())
				.enabledFlagsCount(enabledCount)
				.disabledFlagsCount(disabledCount)
				.evaluations(details)
				.build();
	}

	@Override
	public ClientEvaluationResponse evaluateForClient(String userId, String platform, String version, Boolean isPro) {
		List<FeatureFlag> flags = featureFlagMapper.selectList(new LambdaQueryWrapper<FeatureFlag>().orderByAsc(FeatureFlag::getId));
		Map<String, Boolean> flagMap = new LinkedHashMap<>();
		Map<String, Map<String, Object>> configMap = new LinkedHashMap<>();

		for (FeatureFlag flag : flags) {
			EvaluationDecision decision = evaluateSingleFlag(flag, userId, platform, version, Boolean.TRUE.equals(isPro), false);
			flagMap.put(flag.getKey(), decision.isActive());
			if (decision.isActive()) {
				configMap.put(flag.getKey(), parseJsonToMap(flag.getPayloadJson()));
			}
		}

		return ClientEvaluationResponse.builder()
				.clientPlatform(platform == null ? "ALL" : platform.toUpperCase())
				.appVersion(version == null ? "1.0.0" : version)
				.timestamp(System.currentTimeMillis())
				.flags(flagMap)
				.configs(configMap)
				.build();
	}

	@Override
	public List<FeatureFlagAuditLog> listAuditLogs(String flagKey, int limit) {
		LambdaQueryWrapper<FeatureFlagAuditLog> query = new LambdaQueryWrapper<>();
		if (flagKey != null && !flagKey.isBlank()) {
			query.eq(FeatureFlagAuditLog::getFlagKey, flagKey.trim());
		}
		query.orderByDesc(FeatureFlagAuditLog::getCreateTime);
		query.last("LIMIT " + Math.min(Math.max(limit, 1), 100));
		return auditLogMapper.selectList(query);
	}

	@Override
	public Map<String, Object> getSummaryStats() {
		List<FeatureFlag> flags = featureFlagMapper.selectList(new LambdaQueryWrapper<>());
		long total = flags.size();
		long activeFull = flags.stream().filter(f -> Boolean.TRUE.equals(f.getEnabled()) && f.getRolloutPercentage() == 100).count();
		long phased = flags.stream().filter(f -> Boolean.TRUE.equals(f.getEnabled()) && f.getRolloutPercentage() > 0 && f.getRolloutPercentage() < 100).count();
		long killSwitched = flags.stream().filter(f -> !Boolean.TRUE.equals(f.getEnabled()) || f.getRolloutPercentage() == 0).count();

		Map<String, Object> stats = new LinkedHashMap<>();
		stats.put("totalFlags", total);
		stats.put("activeFullRollout", activeFull);
		stats.put("phasedRollout", phased);
		stats.put("killSwitched", killSwitched);
		return stats;
	}

	// ---------------- Internal evaluation helpers ----------------

	private EvaluationDecision evaluateSingleFlag(FeatureFlag flag, String userId, String platform, String version,
												  boolean isProUser, boolean isInternalTester) {
		// 1. Master Kill-Switch
		if (!Boolean.TRUE.equals(flag.getEnabled())) {
			return new EvaluationDecision(false, 0, false, "Master kill-switch disabled (enabled=false)");
		}

		// 2. Minimum App Version check
		if (version != null && flag.getMinAppVersion() != null && !flag.getMinAppVersion().isBlank()) {
			if (compareSemver(version, flag.getMinAppVersion()) < 0) {
				return new EvaluationDecision(false, 0, false,
						String.format("Client version (%s) is below flag min requirement (%s)", version, flag.getMinAppVersion()));
			}
		}

		// 3. Client Platform check
		if (platform != null && flag.getClientPlatforms() != null && !"ALL".equalsIgnoreCase(flag.getClientPlatforms())) {
			String[] allowed = flag.getClientPlatforms().split(",");
			boolean match = Arrays.stream(allowed).anyMatch(p -> p.trim().equalsIgnoreCase(platform.trim()));
			if (!match) {
				return new EvaluationDecision(false, 0, false,
						String.format("Client platform (%s) not in allowed list (%s)", platform, flag.getClientPlatforms()));
			}
		}

		// 4. Target Audience gating
		String audience = flag.getTargetAudience() == null ? "ALL" : flag.getTargetAudience().toUpperCase();
		if ("INTERNAL_TESTERS".equals(audience) && !isInternalTester) {
			return new EvaluationDecision(false, 0, false, "Audience restricted to internal testers");
		}
		if ("PRO_USERS".equals(audience) && !isProUser) {
			return new EvaluationDecision(false, 0, false, "Audience restricted to Peggy Pro subscribers");
		}
		if ("CUSTOM_USER_IDS".equals(audience)) {
			if (flag.getCustomUserIds() == null || userId == null ||
					!Arrays.asList(flag.getCustomUserIds().split(",")).contains(userId.trim())) {
				return new EvaluationDecision(false, 0, false, "User not in targeted custom user IDs");
			}
		}

		// 5. Rollout percentage & Deterministic Hashing
		int rollout = flag.getRolloutPercentage() == null ? 100 : flag.getRolloutPercentage();
		if (rollout >= 100) {
			return new EvaluationDecision(true, 0, true, "100% active rollout");
		}
		if (rollout <= 0) {
			return new EvaluationDecision(false, 0, false, "0% rollout (inactive)");
		}

		String saltKey = (userId == null || userId.isBlank() ? "anonymous" : userId) + ":" + flag.getKey();
		int bucket = Math.abs(saltKey.hashCode()) % 100;
		boolean withinRollout = bucket < rollout;

		if (withinRollout) {
			return new EvaluationDecision(true, bucket, true,
					String.format("Granted: Cohort hash bucket #%d is within %d%% rollout", bucket, rollout));
		} else {
			return new EvaluationDecision(false, bucket, false,
					String.format("Denied: Cohort hash bucket #%d exceeds %d%% rollout threshold", bucket, rollout));
		}
	}

	private int compareSemver(String v1, String v2) {
		try {
			String[] parts1 = v1.replaceAll("[^0-9.]", "").split("\\.");
			String[] parts2 = v2.replaceAll("[^0-9.]", "").split("\\.");
			int length = Math.max(parts1.length, parts2.length);
			for (int i = 0; i < length; i++) {
				int num1 = i < parts1.length && !parts1[i].isEmpty() ? Integer.parseInt(parts1[i]) : 0;
				int num2 = i < parts2.length && !parts2[i].isEmpty() ? Integer.parseInt(parts2[i]) : 0;
				if (num1 != num2) {
					return num1 - num2;
				}
			}
			return 0;
		} catch (Exception e) {
			return 0; // Fallback to compatible
		}
	}

	private Map<String, Object> parseJsonToMap(String json) {
		if (json == null || json.isBlank()) return Collections.emptyMap();
		try {
			return objectMapper.readValue(json, new TypeReference<Map<String, Object>>() {});
		} catch (Exception e) {
			return Collections.emptyMap();
		}
	}

	private String sanitizeJson(String json) {
		if (json == null || json.isBlank()) return "{}";
		try {
			// Validate format
			Object parsed = objectMapper.readValue(json, Object.class);
			return objectMapper.writeValueAsString(parsed);
		} catch (Exception e) {
			return "{}";
		}
	}

	private void recordAuditLog(String flagKey, String action, String changedBy, String oldVal, String newVal, String reason) {
		try {
			FeatureFlagAuditLog log = new FeatureFlagAuditLog();
			log.setFlagKey(flagKey);
			log.setAction(action);
			log.setChangedBy(changedBy == null || changedBy.isBlank() ? "admin" : changedBy);
			log.setOldValue(oldVal);
			log.setNewValue(newVal);
			log.setReason(reason);
			auditLogMapper.insert(log);
		} catch (Exception e) {
			log.error("Failed to write feature flag audit log: {}", e.getMessage());
		}
	}

	private FeatureFlagDTO toDto(FeatureFlag flag) {
		return FeatureFlagDTO.builder()
				.id(flag.getId())
				.key(flag.getKey())
				.name(flag.getName())
				.description(flag.getDescription())
				.category(flag.getCategory())
				.enabled(flag.getEnabled())
				.rolloutPercentage(flag.getRolloutPercentage())
				.targetAudience(flag.getTargetAudience())
				.customUserIds(flag.getCustomUserIds())
				.minAppVersion(flag.getMinAppVersion())
				.clientPlatforms(flag.getClientPlatforms())
				.payloadJson(flag.getPayloadJson())
				.isSticky(flag.getIsSticky())
				.createTime(flag.getCreateTime())
				.updateTime(flag.getUpdateTime())
				.build();
	}

	private static class EvaluationDecision {
		private final boolean active;
		private final int cohortBucket;
		private final boolean withinRollout;
		private final String reason;

		public EvaluationDecision(boolean active, int cohortBucket, boolean withinRollout, String reason) {
			this.active = active;
			this.cohortBucket = cohortBucket;
			this.withinRollout = withinRollout;
			this.reason = reason;
		}

		public boolean isActive() {
			return active;
		}

		public int getCohortBucket() {
			return cohortBucket;
		}

		public boolean isWithinRollout() {
			return withinRollout;
		}

		public String getReason() {
			return reason;
		}
	}
}
