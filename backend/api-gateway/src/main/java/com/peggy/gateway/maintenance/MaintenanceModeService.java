package com.peggy.gateway.maintenance;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.gateway.infrastructure.cache.RedisKeyConstants;
import com.peggy.gateway.infrastructure.cache.RedisService;
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.Map;
import java.util.concurrent.atomic.AtomicReference;

/**
 * Service managing global gateway maintenance mode state.
 * Uses atomic in-memory cache for ultra-fast, non-blocking evaluation in Gateway filters,
 * backed by Redis for multi-instance persistence.
 */
@Service
public class MaintenanceModeService {

	private static final Logger log = LoggerFactory.getLogger(MaintenanceModeService.class);

	private final RedisService redisService;
	private final ObjectMapper objectMapper;
	private final AtomicReference<MaintenanceState> currentCache;

	public MaintenanceModeService(RedisService redisService) {
		this.redisService = redisService;
		this.objectMapper = new ObjectMapper();
		this.currentCache = new AtomicReference<>(new MaintenanceState());
	}

	@PostConstruct
	public void init() {
		loadFromRedis();
	}

	/**
	 * Fast, non-blocking check whether maintenance mode is currently active.
	 */
	public boolean isMaintenanceActive() {
		MaintenanceState state = currentCache.get();
		if (!state.isEnabled()) {
			return false;
		}

		long now = System.currentTimeMillis();
		// If start time is in future, not active yet
		if (state.getStartTime() != null && state.getStartTime() > now) {
			return false;
		}

		// If estimated end time is specified and has passed, auto-expire could be evaluated or remain until manually turned off.
		// For administrative safety, maintenance remains active until manually turned off, but estimatedEndTime is informative.
		return true;
	}

	/**
	 * Get current maintenance state.
	 */
	public MaintenanceState getState() {
		return currentCache.get();
	}

	/**
	 * 1-Tap Toggle to turn maintenance mode ON or OFF.
	 */
	public MaintenanceState toggle(String updatedBy, String optionalBanner, String optionalTitle, Long estimatedEndTime) {
		MaintenanceState current = currentCache.get();
		boolean nextEnabled = !current.isEnabled();

		MaintenanceState next = new MaintenanceState();
		next.setEnabled(nextEnabled);
		next.setTitle(optionalTitle != null && !optionalTitle.isBlank() ? optionalTitle : current.getTitle());
		next.setBannerMessage(optionalBanner != null && !optionalBanner.isBlank() ? optionalBanner : current.getBannerMessage());
		next.setStartTime(nextEnabled ? System.currentTimeMillis() : null);
		next.setEstimatedEndTime(nextEnabled ? estimatedEndTime : null);
		next.setUpdatedAt(System.currentTimeMillis());
		next.setUpdatedBy(updatedBy != null && !updatedBy.isBlank() ? updatedBy : "ADMIN");

		saveState(next);
		log.info("Global Maintenance Mode toggled: enabled={}, updatedBy={}", nextEnabled, next.getUpdatedBy());
		return next;
	}

	/**
	 * Explicitly update maintenance mode configuration.
	 */
	public MaintenanceState updateConfig(MaintenanceState newConfig, String updatedBy) {
		if (newConfig == null) {
			return currentCache.get();
		}

		MaintenanceState state = new MaintenanceState();
		state.setEnabled(newConfig.isEnabled());
		state.setTitle(newConfig.getTitle() != null && !newConfig.getTitle().isBlank() ? newConfig.getTitle() : MaintenanceState.DEFAULT_TITLE);
		state.setBannerMessage(newConfig.getBannerMessage() != null && !newConfig.getBannerMessage().isBlank() ? newConfig.getBannerMessage() : MaintenanceState.DEFAULT_BANNER);
		state.setStartTime(newConfig.isEnabled() ? (newConfig.getStartTime() != null ? newConfig.getStartTime() : System.currentTimeMillis()) : null);
		state.setEstimatedEndTime(newConfig.getEstimatedEndTime());
		state.setUpdatedAt(System.currentTimeMillis());
		state.setUpdatedBy(updatedBy != null && !updatedBy.isBlank() ? updatedBy : "ADMIN");

		saveState(state);
		log.info("Global Maintenance Mode configuration updated: enabled={}, updatedBy={}", state.isEnabled(), state.getUpdatedBy());
		return state;
	}

	private void saveState(MaintenanceState state) {
		currentCache.set(state);
		try {
			redisService.set(RedisKeyConstants.GATEWAY_MAINTENANCE_MODE, state);
		} catch (Exception e) {
			log.warn("Failed to persist maintenance state to Redis: {}", e.getMessage());
		}
	}

	@SuppressWarnings("unchecked")
	private void loadFromRedis() {
		try {
			Object stored = redisService.get(RedisKeyConstants.GATEWAY_MAINTENANCE_MODE);
			if (stored != null) {
				if (stored instanceof MaintenanceState ms) {
					currentCache.set(ms);
					log.info("Loaded maintenance state from Redis: enabled={}", ms.isEnabled());
				} else if (stored instanceof Map<?, ?> map) {
					MaintenanceState ms = objectMapper.convertValue(map, MaintenanceState.class);
					currentCache.set(ms);
					log.info("Loaded maintenance state from Redis (mapped): enabled={}", ms.isEnabled());
				}
			}
		} catch (Exception e) {
			log.warn("Could not load maintenance state from Redis on startup: {}", e.getMessage());
		}
	}
}
