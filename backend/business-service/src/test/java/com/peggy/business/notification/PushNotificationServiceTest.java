package com.peggy.business.notification;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.MessagingErrorCode;
import com.peggy.business.notification.dto.DeviceTokenRegistrationRequest;
import com.peggy.business.notification.entity.NotificationPreference;
import com.peggy.business.notification.entity.UserDeviceToken;
import com.peggy.business.notification.mapper.NotificationPreferenceMapper;
import com.peggy.business.notification.mapper.UserDeviceTokenMapper;
import com.peggy.business.notification.service.impl.PushNotificationServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PushNotificationServiceTest {

	@Mock
	private UserDeviceTokenMapper deviceTokenMapper;

	@Mock
	private NotificationPreferenceMapper preferenceMapper;

	@Mock
	private FirebaseMessaging firebaseMessaging;

	private PushNotificationServiceImpl pushService;

	@BeforeEach
	void setUp() {
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, UserDeviceToken.class);
		TableInfoHelper.initTableInfo(assistant, NotificationPreference.class);

		pushService = new PushNotificationServiceImpl(
				deviceTokenMapper,
				preferenceMapper,
				Optional.of(firebaseMessaging)
		);
	}

	@Test
	@DisplayName("registerDeviceToken inserts new token when not already registered")
	void testRegisterNewToken() {
		when(deviceTokenMapper.selectOne(any())).thenReturn(null);

		DeviceTokenRegistrationRequest request = DeviceTokenRegistrationRequest.builder()
				.token("fcm-token-12345")
				.deviceType("ANDROID")
				.deviceName("Pixel 8")
				.build();

		UserDeviceToken token = pushService.registerDeviceToken(101L, request);

		assertNotNull(token);
		assertEquals(101L, token.getUserId());
		assertEquals("fcm-token-12345", token.getToken());
		assertEquals("ANDROID", token.getDeviceType());
		assertEquals("Pixel 8", token.getDeviceName());
		verify(deviceTokenMapper).insert(any(UserDeviceToken.class));
	}

	@Test
	@DisplayName("registerDeviceToken reactivates and updates existing token")
	void testRegisterExistingToken() {
		UserDeviceToken existing = new UserDeviceToken();
		existing.setId(5L);
		existing.setUserId(101L);
		existing.setToken("fcm-token-12345");
		existing.setDeleted(1);

		when(deviceTokenMapper.selectOne(any())).thenReturn(existing);

		DeviceTokenRegistrationRequest request = DeviceTokenRegistrationRequest.builder()
				.token("fcm-token-12345")
				.deviceType("IOS")
				.deviceName("iPhone 15")
				.build();

		UserDeviceToken token = pushService.registerDeviceToken(101L, request);

		assertEquals(0, token.getDeleted());
		assertEquals("IOS", token.getDeviceType());
		assertEquals("iPhone 15", token.getDeviceName());
		verify(deviceTokenMapper).updateById(existing);
	}

	@Test
	@DisplayName("unregisterDeviceToken marks token as deleted")
	void testUnregisterToken() {
		UserDeviceToken existing = new UserDeviceToken();
		existing.setId(5L);
		existing.setUserId(101L);
		existing.setToken("fcm-token-12345");
		existing.setDeleted(0);

		when(deviceTokenMapper.selectOne(any())).thenReturn(existing);

		pushService.unregisterDeviceToken(101L, "fcm-token-12345");

		assertEquals(1, existing.getDeleted());
		verify(deviceTokenMapper).updateById(existing);
	}

	@Test
	@DisplayName("sendPushToUser returns false when user has muted PUSH channel for category")
	void testSendPushMuted() {
		NotificationPreference pref = new NotificationPreference();
		pref.setUserId(101L);
		pref.setCategory("POCKET");
		pref.setChannel("PUSH");
		pref.setIsEnabled(false);

		when(preferenceMapper.selectOne(any())).thenReturn(pref);

		boolean sent = pushService.sendPushToUser(101L, "Title", "Body", Map.of(), "POCKET");

		assertFalse(sent);
		verify(deviceTokenMapper, never()).selectActiveByUserId(any());
	}

	@Test
	@DisplayName("sendPushToUser succeeds in mock mode when FirebaseMessaging is empty")
	void testSendPushMockMode() {
		PushNotificationServiceImpl mockPushService = new PushNotificationServiceImpl(
				deviceTokenMapper,
				preferenceMapper,
				Optional.empty()
		);

		UserDeviceToken dt = new UserDeviceToken();
		dt.setToken("token-abc");
		when(deviceTokenMapper.selectActiveByUserId(101L)).thenReturn(List.of(dt));

		boolean result = mockPushService.sendPushToUser(101L, "Test Title", "Test Body", Map.of(), "SYSTEM");

		assertTrue(result);
	}

	@Test
	@DisplayName("sendPushToUser prunes invalid token when FCM throws UNREGISTERED error")
	void testSendPushPrunesInvalidToken() throws Exception {
		UserDeviceToken dt = new UserDeviceToken();
		dt.setId(99L);
		dt.setToken("invalid-fcm-token");
		dt.setDeleted(0);

		when(deviceTokenMapper.selectActiveByUserId(101L)).thenReturn(List.of(dt));

		FirebaseMessagingException exception = mock(FirebaseMessagingException.class);
		when(exception.getMessagingErrorCode()).thenReturn(MessagingErrorCode.UNREGISTERED);
		when(firebaseMessaging.send(any())).thenThrow(exception);

		boolean sent = pushService.sendPushToUser(101L, "Title", "Body", Map.of(), "SYSTEM");

		assertFalse(sent);
		assertEquals(1, dt.getDeleted());
		verify(deviceTokenMapper).updateById(dt);
	}
}
