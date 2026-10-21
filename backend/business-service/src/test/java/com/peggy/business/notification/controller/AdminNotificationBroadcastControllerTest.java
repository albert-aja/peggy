package com.peggy.business.notification.controller;

import com.peggy.business.notification.dto.BroadcastNotificationRequest;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminNotificationBroadcastControllerTest {

	@Mock
	private NotificationService notificationService;

	@Mock
	private PocketMapper pocketMapper;

	@Mock
	private PocketUserMapper pocketUserMapper;

	private AdminNotificationBroadcastController controller;

	@BeforeEach
	void setUp() {
		controller = new AdminNotificationBroadcastController(
				notificationService,
				pocketMapper,
				pocketUserMapper
		);
	}

	@Test
	@DisplayName("dispatchBroadcast sends system notification to all pocket users")
	void testDispatchBroadcast() {
		Pocket p1 = new Pocket();
		p1.setUserId(10L);
		when(pocketMapper.selectList(any())).thenReturn(List.of(p1));

		PocketUser pu1 = new PocketUser();
		pu1.setUserId(20L);
		when(pocketUserMapper.selectList(any())).thenReturn(List.of(pu1));

		BroadcastNotificationRequest req = BroadcastNotificationRequest.builder()
				.title("Service Update")
				.content("App upgraded to v2.0")
				.category("ANNOUNCEMENT")
				.priority("HIGH")
				.targetAudience("ALL_USERS")
				.build();

		BaseResponse<Map<String, Object>> response = controller.dispatchBroadcast(req);

		assertNotNull(response);
		assertTrue(response.isSuccess());
		Map<String, Object> data = response.getData();
		assertNotNull(data);
		assertEquals("Service Update", data.get("title"));
		assertEquals("DELIVERED", data.get("status"));
		assertEquals(2, data.get("recipientsCount"));

		ArgumentCaptor<NotificationEvent> captor = ArgumentCaptor.forClass(NotificationEvent.class);
		verify(notificationService, times(1)).dispatch(captor.capture());
		NotificationEvent event = captor.getValue();
		assertEquals("SYSTEM_ANNOUNCEMENT", event.getNotificationType());
		assertEquals("ANNOUNCEMENT", event.getCategory());
		assertEquals("HIGH", event.getPriority());
		assertEquals("Service Update", event.getDefaultTitle());
		assertTrue(event.getRecipientUserIds().contains(10L));
		assertTrue(event.getRecipientUserIds().contains(20L));
	}

	@Test
	@DisplayName("getBroadcasts returns broadcast history")
	void testGetBroadcasts() {
		BaseResponse<List<Map<String, Object>>> response = controller.getBroadcasts();
		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertNotNull(response.getData());
	}
}
