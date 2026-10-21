package com.peggy.business.notification;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.peggy.business.notification.dto.NotificationEvent;
import com.peggy.business.notification.dto.NotificationPocketPreferenceDTO;
import com.peggy.business.notification.dto.NotificationPreferenceDTO;
import com.peggy.business.notification.dto.NotificationUnreadCountDTO;
import com.peggy.business.notification.entity.Notification;
import com.peggy.business.notification.entity.NotificationPocketPreference;
import com.peggy.business.notification.entity.NotificationPreference;
import com.peggy.business.notification.entity.NotificationRecipient;
import com.peggy.business.notification.mapper.NotificationMapper;
import com.peggy.business.notification.mapper.NotificationPocketPreferenceMapper;
import com.peggy.business.notification.mapper.NotificationPreferenceMapper;
import com.peggy.business.notification.mapper.NotificationRecipientMapper;
import com.peggy.business.notification.service.NotificationTemplateResolver;
import com.peggy.business.notification.service.PushNotificationService;
import com.peggy.business.notification.service.impl.NotificationServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class NotificationServiceTest {

	@Mock
	private NotificationMapper notificationMapper;

	@Mock
	private NotificationRecipientMapper recipientMapper;

	@Mock
	private NotificationPreferenceMapper preferenceMapper;

	@Mock
	private NotificationPocketPreferenceMapper pocketPreferenceMapper;

	@Spy
	private NotificationTemplateResolver templateResolver = new NotificationTemplateResolver();

	@Mock
	private PushNotificationService pushNotificationService;

	@InjectMocks
	private NotificationServiceImpl notificationService;

	@BeforeEach
	void setUp() {
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, Notification.class);
		TableInfoHelper.initTableInfo(assistant, NotificationRecipient.class);
		TableInfoHelper.initTableInfo(assistant, NotificationPreference.class);
		TableInfoHelper.initTableInfo(assistant, NotificationPocketPreference.class);
		org.springframework.test.util.ReflectionTestUtils.setField(notificationService, "baseMapper", notificationMapper);
	}

	@Test
	@DisplayName("Dispatching typed notification creates master record and recipient records with resolved template text")
	void testDispatchTypedNotificationWithTemplate() {
		NotificationEvent event = NotificationEvent.builder()
				.notificationType("pocket.invitation_received")
				.category("POCKET")
				.priority("HIGH")
				.actorType("USER")
				.actorId(100L)
				.referenceType("POCKET")
				.referenceId(10L)
				.templateKey("pocket.invitation_received")
				.templateParams(Map.of("pocketName", "Vacation Trip"))
				.recipientUserIds(List.of(200L, 300L))
				.build();

		when(notificationMapper.insert(any(Notification.class))).thenAnswer(inv -> {
			Notification n = inv.getArgument(0);
			n.setId(99L);
			return 1;
		});

		notificationService.dispatch(event);

		ArgumentCaptor<Notification> notifCaptor = ArgumentCaptor.forClass(Notification.class);
		verify(notificationMapper).insert(notifCaptor.capture());
		Notification savedNotif = notifCaptor.getValue();
		assertEquals("pocket.invitation_received", savedNotif.getNotificationType());
		assertEquals("POCKET", savedNotif.getCategory());

		ArgumentCaptor<NotificationRecipient> recCaptor = ArgumentCaptor.forClass(NotificationRecipient.class);
		verify(recipientMapper, times(2)).insert(recCaptor.capture());
		List<NotificationRecipient> savedRecipients = recCaptor.getAllValues();

		assertEquals(2, savedRecipients.size());
		assertEquals(200L, savedRecipients.get(0).getRecipientUserId());
		assertEquals("Pocket Invitation", savedRecipients.get(0).getRenderedTitle());
		assertTrue(savedRecipients.get(0).getRenderedBody().contains("Vacation Trip"));

		assertEquals(300L, savedRecipients.get(1).getRecipientUserId());
		assertFalse(savedRecipients.get(1).getIsRead());
		assertFalse(savedRecipients.get(1).getIsSeen());
	}

	@Test
	@DisplayName("Unread and unseen counts query recipient mapper")
	void testUnreadAndUnseenCount() {
		when(recipientMapper.countUnread(100L)).thenReturn(5L);
		when(recipientMapper.countUnseen(100L)).thenReturn(2L);

		NotificationUnreadCountDTO counts = notificationService.getUnreadCount(100L);

		assertEquals(5L, counts.getUnreadCount());
		assertEquals(2L, counts.getUnseenCount());
	}

	@Test
	@DisplayName("Category preference muting prevents notification delivery for that category")
	void testCategoryPreferenceMutesNotification() {
		Long recipientId = 200L;

		NotificationPreference mutedPref = new NotificationPreference();
		mutedPref.setUserId(recipientId);
		mutedPref.setCategory("TRANSACTION");
		mutedPref.setIsEnabled(false);

		when(preferenceMapper.selectOne(any())).thenReturn(mutedPref);

		NotificationEvent event = NotificationEvent.builder()
				.notificationType("transaction.created")
				.category("TRANSACTION")
				.priority("NORMAL")
				.recipientUserIds(List.of(recipientId))
				.defaultTitle("Transaction Alert")
				.defaultBody("New transaction")
				.build();

		notificationService.dispatch(event);

		// Must not save master notification or recipient
		verify(notificationMapper, never()).insert(any(Notification.class));
		verify(recipientMapper, never()).insert(any(NotificationRecipient.class));
	}

	@Test
	@DisplayName("Critical priority notifications bypass user mute preferences")
	void testCriticalPriorityBypassesMute() {
		Long recipientId = 200L;

		NotificationEvent criticalEvent = NotificationEvent.builder()
				.notificationType("security.suspicious_login")
				.category("SECURITY")
				.priority("CRITICAL")
				.recipientUserIds(List.of(recipientId))
				.defaultTitle("Security Alert")
				.defaultBody("Unusual login detected")
				.build();

		when(notificationMapper.insert(any(Notification.class))).thenAnswer(inv -> {
			Notification n = inv.getArgument(0);
			n.setId(77L);
			return 1;
		});

		notificationService.dispatch(criticalEvent);

		// Critical notification must be saved despite any preference check
		verify(notificationMapper).insert(any(Notification.class));
		verify(recipientMapper).insert(any(NotificationRecipient.class));
	}

	@Test
	@DisplayName("Pocket mute preference prevents pocket-scoped non-critical notifications")
	void testPocketMutePreference() {
		Long recipientId = 200L;
		Long pocketId = 15L;

		NotificationPocketPreference pocketPref = new NotificationPocketPreference();
		pocketPref.setUserId(recipientId);
		pocketPref.setPocketId(pocketId);
		pocketPref.setIsMuted(true);

		when(pocketPreferenceMapper.selectOne(any())).thenReturn(pocketPref);

		NotificationEvent pocketEvent = NotificationEvent.builder()
				.notificationType("pocket.activity")
				.category("POCKET")
				.priority("NORMAL")
				.referenceType("POCKET")
				.referenceId(pocketId)
				.recipientUserIds(List.of(recipientId))
				.defaultTitle("Activity")
				.defaultBody("Member added a transaction")
				.build();

		notificationService.dispatch(pocketEvent);

		verify(notificationMapper, never()).insert(any(Notification.class));
		verify(recipientMapper, never()).insert(any(NotificationRecipient.class));
	}
}
