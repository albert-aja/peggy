package com.peggy.base.featureflag.service;

import com.peggy.base.featureflag.dto.*;
import com.peggy.base.featureflag.entity.FeatureFlagAuditLog;

import java.util.List;
import java.util.Map;

public interface FeatureFlagService {

	List<FeatureFlagDTO> listAllFlags(String category, String search);

	FeatureFlagDTO getFlagById(Long id);

	FeatureFlagDTO getFlagByKey(String key);

	FeatureFlagDTO createFlag(FeatureFlagCreateRequest request, String adminUser);

	FeatureFlagDTO updateFlag(Long id, FeatureFlagUpdateRequest request, String adminUser);

	FeatureFlagDTO toggleFlag(Long id, FeatureFlagToggleRequest request, String adminUser);

	FeatureFlagDTO updateRollout(Long id, FeatureFlagRolloutRequest request, String adminUser);

	boolean deleteFlag(Long id, String adminUser);

	Map<String, Object> seedDefaultsIfEmpty();

	FeatureFlagSimulationResult simulate(FeatureFlagSimulationRequest request);

	ClientEvaluationResponse evaluateForClient(String userId, String platform, String version, Boolean isPro);

	List<FeatureFlagAuditLog> listAuditLogs(String flagKey, int limit);

	Map<String, Object> getSummaryStats();
}
