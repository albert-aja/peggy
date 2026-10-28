package com.peggy.base.modular.service;

import com.peggy.base.modular.dto.AppModuleDTO;
import com.peggy.base.modular.dto.ModuleAvailabilityRequest;
import java.util.List;
import java.util.Map;

public interface ModularFeatureService {

	/**
	 * Returns module catalog resolved for a client request (incorporating user preferences and administrative availability).
	 */
	List<AppModuleDTO> getModuleCatalog(String userId, String platform, String appVersion);

	/**
	 * Returns map of user activation preferences (moduleKey -> enabled).
	 */
	Map<String, Boolean> getUserPreferences(String userId);

	/**
	 * Toggles user activation state for a module.
	 * Core modules cannot be disabled.
	 */
	boolean toggleUserModule(String userId, String moduleKey, boolean enabled);

	/**
	 * Updates administrative availability and target audience policies for a module.
	 */
	boolean updateModuleAvailability(String moduleKey, ModuleAvailabilityRequest request);

	/**
	 * Returns full module catalog for the administrative console.
	 */
	List<AppModuleDTO> getAllModulesForAdmin();
}
