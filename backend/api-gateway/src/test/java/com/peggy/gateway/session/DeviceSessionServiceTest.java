package com.peggy.gateway.session;

import com.peggy.gateway.infrastructure.cache.RedisService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

class DeviceSessionServiceTest {

	/** In-memory RedisService stand-in (only the methods the session service touches). */
	static class FakeRedis extends RedisService {
		final Map<String, Map<Object, Object>> hashes = new HashMap<>();
		final Map<String, Object> values = new HashMap<>();

		FakeRedis() {
			super(null);
		}

		@Override
		public void hashPut(String key, String field, Object value) {
			hashes.computeIfAbsent(key, k -> new HashMap<>()).put(field, value);
		}

		@Override
		public Object hashGet(String key, String field) {
			return hashes.getOrDefault(key, Map.of()).get(field);
		}

		@Override
		public Map<Object, Object> hashGetAll(String key) {
			return hashes.getOrDefault(key, Map.of());
		}

		@Override
		public void hashDelete(String key, String field) {
			Map<Object, Object> h = hashes.get(key);
			if (h != null) h.remove(field);
		}

		@Override
		public void revokeDevice(Long userId, String deviceId, long at, long ttl) {
			values.put(userId + ":" + deviceId, at);
		}

		@Override
		public Long getDeviceRevokedAt(Long userId, String deviceId) {
			Object v = values.get(userId + ":" + deviceId);
			return v == null ? null : (Long) v;
		}
	}

	private DeviceSessionService service;

	@BeforeEach
	void setUp() {
		service = new DeviceSessionService(new FakeRedis());
	}

	@Test
	@DisplayName("Registered devices are listed newest-active first with current flag")
	void listsDevices() {
		service.register(1L, "a", "Pixel", "ANDROID", "1.1.1.1", 1000L, 1000L);
		service.register(1L, "b", "iPhone", "IOS", "2.2.2.2", 2000L, 2000L);

		List<DeviceSessionService.SessionView> list = service.list(1L, "a");

		assertThat(list).extracting(DeviceSessionService.SessionView::deviceId).containsExactly("b", "a");
		assertThat(list.get(1).current()).isTrue();
		assertThat(list.get(0).current()).isFalse();
	}

	@Test
	@DisplayName("Heartbeat keeps createdAt and bumps lastActiveAt")
	void heartbeat() {
		service.register(1L, "a", "Pixel", "ANDROID", "", 1000L, 1000L);
		DeviceSessionService.SessionView v = service.register(1L, "a", "Pixel", "ANDROID", "", 1000L, 5000L);

		assertThat(v.createdAt()).isEqualTo(1000L);
		assertThat(v.lastActiveAt()).isEqualTo(5000L);
		assertThat(service.list(1L, "a")).hasSize(1);
	}

	@Test
	@DisplayName("Revoked device rejects old tokens but accepts a fresh login")
	void revokeThenRelogin() {
		service.register(1L, "a", "Pixel", "ANDROID", "", 1000L, 1000L);
		service.revoke(1L, "a", 3000L);

		assertThat(service.list(1L, null)).isEmpty();
		assertThat(service.register(1L, "a", "Pixel", "ANDROID", "", 2000L, 3500L)).isNull();
		assertThat(service.register(1L, "a", "Pixel", "ANDROID", "", 4000L, 4000L)).isNotNull();
	}

	@Test
	@DisplayName("revokeOthers keeps only the calling device")
	void revokeOthers() {
		service.register(1L, "a", "A", "ANDROID", "", 1L, 1L);
		service.register(1L, "b", "B", "ANDROID", "", 1L, 2L);
		service.register(1L, "c", "C", "IOS", "", 1L, 3L);

		int revoked = service.revokeOthers(1L, "a", 10L);

		assertThat(revoked).isEqualTo(2);
		assertThat(service.list(1L, "a")).extracting(DeviceSessionService.SessionView::deviceId).containsExactly("a");
		assertThat(service.isRevoked(1L, "b", 5L)).isTrue();
	}

	@Test
	@DisplayName("Sessions are isolated per user")
	void perUserIsolation() {
		service.register(1L, "a", "A", "ANDROID", "", 1L, 1L);
		assertThat(service.list(2L, "a")).isEmpty();
	}
}
