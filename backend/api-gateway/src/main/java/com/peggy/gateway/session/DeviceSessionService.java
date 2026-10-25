package com.peggy.gateway.session;

import com.peggy.gateway.infrastructure.cache.RedisKeyConstants;
import com.peggy.gateway.infrastructure.cache.RedisService;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Multi-device session registry. Every signed-in device registers (and heartbeats) here;
 * users can list their devices and revoke any of them remotely. Revocation is enforced in
 * {@code AuthFilter}: tokens issued to the device at or before the revocation instant are rejected,
 * while a fresh login on that device is accepted again.
 */
@Service
public class DeviceSessionService {

	/** Revocation markers outlive any realistic access-token lifetime. */
	static final long REVOCATION_TTL_SECONDS = 30L * 24 * 3600;
	static final int MAX_DEVICES_PER_USER = 20;

	private final RedisService redisService;

	public DeviceSessionService(RedisService redisService) {
		this.redisService = redisService;
	}

	public record SessionView(String deviceId, String deviceName, String platform, String ip,
							  long createdAt, long lastActiveAt, boolean current) {
	}

	/**
	 * Register or refresh a device session.
	 *
	 * @param tokenIssuedAtMillis iat of the caller's token; a token older than a revocation is refused.
	 * @return the session, or null when this token was revoked remotely.
	 */
	public SessionView register(Long userId, String deviceId, String deviceName, String platform,
								String ip, Long tokenIssuedAtMillis, long nowMillis) {
		if (isRevoked(userId, deviceId, tokenIssuedAtMillis)) {
			return null;
		}
		String key = String.format(RedisKeyConstants.USER_SESSIONS, userId);
		Object existing = redisService.hashGet(key, deviceId);
		long createdAt = nowMillis;
		if (existing instanceof Map<?, ?> m && m.get("createdAt") instanceof Number n) {
			createdAt = n.longValue();
		}

		Map<String, Object> entry = new LinkedHashMap<>();
		entry.put("deviceId", deviceId);
		entry.put("deviceName", sanitize(deviceName, "Unknown device"));
		entry.put("platform", sanitize(platform, "UNKNOWN"));
		entry.put("ip", sanitize(ip, ""));
		entry.put("createdAt", createdAt);
		entry.put("lastActiveAt", nowMillis);
		redisService.hashPut(key, deviceId, entry);
		pruneOldest(userId);
		return toView(entry, deviceId);
	}

	public List<SessionView> list(Long userId, String currentDeviceId) {
		String key = String.format(RedisKeyConstants.USER_SESSIONS, userId);
		List<SessionView> out = new ArrayList<>();
		for (Object v : redisService.hashGetAll(key).values()) {
			if (v instanceof Map<?, ?> m) {
				out.add(toView(m, currentDeviceId));
			}
		}
		out.sort(Comparator.comparingLong(SessionView::lastActiveAt).reversed());
		return out;
	}

	public void revoke(Long userId, String deviceId, long nowMillis) {
		redisService.revokeDevice(userId, deviceId, nowMillis, REVOCATION_TTL_SECONDS);
		redisService.hashDelete(String.format(RedisKeyConstants.USER_SESSIONS, userId), deviceId);
	}

	/** @return number of devices revoked. */
	public int revokeOthers(Long userId, String keepDeviceId, long nowMillis) {
		int count = 0;
		for (SessionView s : list(userId, keepDeviceId)) {
			if (!s.deviceId().equals(keepDeviceId)) {
				revoke(userId, s.deviceId(), nowMillis);
				count++;
			}
		}
		return count;
	}

	public boolean isRevoked(Long userId, String deviceId, Long tokenIssuedAtMillis) {
		Long revokedAt = redisService.getDeviceRevokedAt(userId, deviceId);
		if (revokedAt == null) {
			return false;
		}
		return tokenIssuedAtMillis == null || tokenIssuedAtMillis <= revokedAt;
	}

	private void pruneOldest(Long userId) {
		List<SessionView> all = list(userId, null);
		if (all.size() <= MAX_DEVICES_PER_USER) {
			return;
		}
		String key = String.format(RedisKeyConstants.USER_SESSIONS, userId);
		for (SessionView s : all.subList(MAX_DEVICES_PER_USER, all.size())) {
			redisService.hashDelete(key, s.deviceId());
		}
	}

	private static SessionView toView(Map<?, ?> m, String currentDeviceId) {
		String id = String.valueOf(m.get("deviceId"));
		return new SessionView(
				id,
				String.valueOf(m.get("deviceName")),
				String.valueOf(m.get("platform")),
				String.valueOf(m.get("ip")),
				m.get("createdAt") instanceof Number c ? c.longValue() : 0L,
				m.get("lastActiveAt") instanceof Number l ? l.longValue() : 0L,
				id.equals(currentDeviceId));
	}

	private static String sanitize(String value, String fallback) {
		if (value == null || value.isBlank()) {
			return fallback;
		}
		String trimmed = value.trim();
		return trimmed.length() > 80 ? trimmed.substring(0, 80) : trimmed;
	}
}
