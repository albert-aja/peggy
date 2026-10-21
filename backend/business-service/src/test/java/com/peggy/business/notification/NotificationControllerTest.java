package com.peggy.business.notification;

import com.peggy.business.notification.controller.NotificationController;
import com.peggy.business.notification.converter.NotificationConverter;
import com.peggy.business.notification.dto.DeviceTokenRegistrationRequest;
import com.peggy.business.notification.dto.NotificationDTO;
import com.peggy.business.notification.dto.NotificationUnreadCountDTO;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.notification.service.PushNotificationService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class NotificationControllerTest {

	@Mock
	private NotificationService notificationService;

	@Mock
	private NotificationConverter notificationConverter;

	@Mock
	private PushNotificationService pushNotificationService;

	private NotificationController controller;

	private final Long userId = 100L;

	@BeforeEach
	void setUp() {
		controller = new NotificationController(
				notificationService,
				notificationConverter,
				pushNotificationService
		);
	}

	@Test
	@DisplayName("list delegates to notificationService")
	void testListNotifications() {
		when(notificationService.listDetailedByUserId(eq(userId), isNull(), isNull(), eq(1), eq(20)))
				.thenReturn(Collections.emptyList());

		BaseResponse<List<NotificationDTO>> resp = controller.list(userId, null, null, 1, 20);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertTrue(resp.getData().isEmpty());
	}

	@Test
	@DisplayName("getUnreadCount delegates to notificationService")
	void testGetUnreadCount() {
		when(notificationService.getUnreadCount(userId))
				.thenReturn(NotificationUnreadCountDTO.builder().unreadCount(3L).unseenCount(2L).build());

		BaseResponse<NotificationUnreadCountDTO> resp = controller.getUnreadCount(userId);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertEquals(3L, resp.getData().getUnreadCount());
		assertEquals(2L, resp.getData().getUnseenCount());
	}

	@Test
	@DisplayName("registerDeviceToken delegates to pushNotificationService")
	void testRegisterDeviceToken() {
		DeviceTokenRegistrationRequest request = DeviceTokenRegistrationRequest.builder()
				.token("fcm-device-token-abc")
				.deviceType("ANDROID")
				.deviceName("Samsung Galaxy S24")
				.build();

		BaseResponse<Void> resp = controller.registerDeviceToken(userId, request);

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		verify(pushNotificationService).registerDeviceToken(eq(userId), eq(request));
	}

	@Test
	@DisplayName("unregisterDeviceToken delegates to pushNotificationService")
	void testUnregisterDeviceToken() {
		BaseResponse<Void> resp = controller.unregisterDeviceToken(userId, "fcm-device-token-abc");

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		verify(pushNotificationService).unregisterDeviceToken(eq(userId), eq("fcm-device-token-abc"));
	}

	@Test
	@DisplayName("sendTestPush delegates to pushNotificationService")
	void testSendTestPush() {
		when(pushNotificationService.sendPushToUser(eq(userId), anyString(), anyString(), anyMap(), anyString()))
				.thenReturn(true);

		BaseResponse<Boolean> resp = controller.sendTestPush(userId, "Hello Peggy", "Test message", "SYSTEM");

		assertNotNull(resp);
		assertTrue(resp.isSuccess());
		assertTrue(resp.getData());
	}
}
