package com.peggy.business.notification.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.notification.dto.*;
import com.peggy.business.notification.entity.Notification;
import com.peggy.business.notification.entity.NotificationPocketPreference;
import com.peggy.business.notification.entity.NotificationPreference;
import com.peggy.business.notification.entity.NotificationRecipient;
import com.peggy.business.notification.mapper.NotificationMapper;
import com.peggy.business.notification.mapper.NotificationPocketPreferenceMapper;
import com.peggy.business.notification.mapper.NotificationPreferenceMapper;
import com.peggy.business.notification.mapper.NotificationRecipientMapper;
import com.peggy.business.notification.service.NotificationService;
import com.peggy.business.notification.service.NotificationTemplateResolver;
import com.peggy.business.notification.service.PushNotificationService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationServiceImpl
		extends ServiceImpl<NotificationMapper, Notification>
		implements NotificationService {

	private final NotificationRecipientMapper recipientMapper;
	private final NotificationPreferenceMapper preferenceMapper;
	private final NotificationPocketPreferenceMapper pocketPreferenceMapper;
	private final NotificationTemplateResolver templateResolver;
	private final PushNotificationService pushNotificationService;
	private final ObjectMapper objectMapper = new ObjectMapper();

	@Override
	@Transactional
	public boolean save(Notification entity) {
		if (entity == null) {
			return false;
		}
		if (entity.getNotificationType() == null) {
			entity.setNotificationType("legacy.notice");
		}
		if (entity.getCategory() == null) {
			entity.setCategory("SYSTEM");
		}
		if (entity.getPriority() == null) {
			entity.setPriority("NORMAL");
		}
		if (entity.getTemplateKey() == null) {
			entity.setTemplateKey("legacy");
		}
		if (entity.getDefaultDeliveryMode() == null) {
			entity.setDefaultDeliveryMode("IMMEDIATE");
		}

		boolean saved = super.save(entity);
		if (saved && entity.getUserId() != null) {
			NotificationRecipient recipient = new NotificationRecipient();
			recipient.setNotificationId(entity.getId());
			recipient.setRecipientUserId(entity.getUserId());
			recipient.setRenderedTitle(entity.getTitle() != null ? entity.getTitle() : "Notification");
			recipient.setRenderedBody(entity.getContent() != null ? entity.getContent() : "");
			recipient.setIsRead(Boolean.TRUE.equals(entity.getIsRead()));
			recipient.setIsSeen(Boolean.TRUE.equals(entity.getIsSeen()));
			recipientMapper.insert(recipient);
		}
		return saved;
	}

	@Override
	public List<Notification> listByUserId(Long userId) {
		if (userId == null) {
			return Collections.emptyList();
		}
		List<NotificationRecipient> recipients = recipientMapper.selectList(
				new LambdaQueryWrapper<NotificationRecipient>()
						.eq(NotificationRecipient::getRecipientUserId, userId)
						.eq(NotificationRecipient::getDeleted, 0)
						.orderByDesc(NotificationRecipient::getCreateTime)
		);
		if (recipients == null || recipients.isEmpty()) {
			return Collections.emptyList();
		}

		List<Notification> result = new ArrayList<>();
		for (NotificationRecipient nr : recipients) {
			Notification n = getById(nr.getNotificationId());
			if (n == null) {
				n = new Notification();
				n.setId(nr.getId());
				n.setCreateTime(nr.getCreateTime());
				n.setUpdateTime(nr.getUpdateTime());
			}
			n.setUserId(nr.getRecipientUserId());
			n.setTitle(nr.getRenderedTitle());
			n.setContent(nr.getRenderedBody());
			n.setIsRead(nr.getIsRead());
			n.setIsSeen(nr.getIsSeen());
			n.setSeenAt(nr.getSeenAt());
			n.setReadAt(nr.getReadAt());
			result.add(n);
		}
		return result;
	}

	@Override
	public List<NotificationDTO> listDetailedByUserId(Long userId, String category, Boolean isRead, int page, int size) {
		if (userId == null) {
			return Collections.emptyList();
		}
		int safePage = Math.max(1, page);
		int safeSize = Math.max(1, Math.min(size, 100));

		LambdaQueryWrapper<NotificationRecipient> wrapper = new LambdaQueryWrapper<NotificationRecipient>()
				.eq(NotificationRecipient::getRecipientUserId, userId)
				.eq(NotificationRecipient::getDeleted, 0);

		if (isRead != null) {
			wrapper.eq(NotificationRecipient::getIsRead, isRead);
		}
		wrapper.orderByDesc(NotificationRecipient::getCreateTime);

		List<NotificationRecipient> recipients = recipientMapper.selectList(wrapper);
		if (recipients == null || recipients.isEmpty()) {
			return Collections.emptyList();
		}

		List<NotificationDTO> dtoList = new ArrayList<>();
		for (NotificationRecipient nr : recipients) {
			Notification notif = getById(nr.getNotificationId());
			if (category != null && !category.isBlank() && notif != null) {
				if (!category.equalsIgnoreCase(notif.getCategory())) {
					continue;
				}
			}

			dtoList.add(NotificationDTO.builder()
					.id(nr.getId())
					.userId(nr.getRecipientUserId())
					.title(nr.getRenderedTitle())
					.content(nr.getRenderedBody())
					.isRead(nr.getIsRead())
					.isSeen(nr.getIsSeen())
					.seenAt(nr.getSeenAt())
					.readAt(nr.getReadAt())
					.notificationType(notif != null ? notif.getNotificationType() : null)
					.category(notif != null ? notif.getCategory() : null)
					.priority(notif != null ? notif.getPriority() : null)
					.referenceType(notif != null ? notif.getReferenceType() : null)
					.referenceId(notif != null ? notif.getReferenceId() : null)
					.deepLink(notif != null ? notif.getDeepLink() : null)
					.createTime(nr.getCreateTime())
					.updateTime(nr.getUpdateTime())
					.build());
		}

		int startIndex = (safePage - 1) * safeSize;
		if (startIndex >= dtoList.size()) {
			return Collections.emptyList();
		}
		int endIndex = Math.min(startIndex + safeSize, dtoList.size());
		return dtoList.subList(startIndex, endIndex);
	}

	@Override
	@Transactional
	public Notification markAsRead(Long userId, Long id) {
		NotificationRecipient recipient = recipientMapper.selectById(id);
		if (recipient == null || !userId.equals(recipient.getRecipientUserId())) {
			// Fallback check: maybe caller passed notificationId instead of recipientId
			List<NotificationRecipient> byNotif = recipientMapper.selectList(
					new LambdaQueryWrapper<NotificationRecipient>()
							.eq(NotificationRecipient::getNotificationId, id)
							.eq(NotificationRecipient::getRecipientUserId, userId)
			);
			if (byNotif != null && !byNotif.isEmpty()) {
				recipient = byNotif.get(0);
			}
		}

		if (recipient == null || !userId.equals(recipient.getRecipientUserId())) {
			throw new BusinessException("NOTIFICATION_NOT_FOUND", "Notification not found: " + id);
		}

		recipient.setIsRead(true);
		recipient.setReadAt(LocalDateTime.now());
		recipient.setUpdateTime(LocalDateTime.now());
		recipientMapper.updateById(recipient);

		Notification entity = getById(recipient.getNotificationId());
		if (entity == null) {
			entity = new Notification();
			entity.setId(recipient.getId());
		}
		entity.setUserId(recipient.getRecipientUserId());
		entity.setTitle(recipient.getRenderedTitle());
		entity.setContent(recipient.getRenderedBody());
		entity.setIsRead(true);
		entity.setReadAt(recipient.getReadAt());
		return entity;
	}

	@Override
	@Transactional
	public void markAllAsRead(Long userId) {
		if (userId != null) {
			recipientMapper.markAllAsRead(userId, LocalDateTime.now());
		}
	}

	@Override
	@Transactional
	public void markAsSeen(Long userId, List<Long> notificationIds) {
		if (userId == null) {
			return;
		}
		LocalDateTime now = LocalDateTime.now();
		if (notificationIds == null || notificationIds.isEmpty()) {
			recipientMapper.markAllAsSeen(userId, now);
		} else {
			recipientMapper.markAsSeenBatch(userId, notificationIds, now);
		}
	}

	@Override
	public NotificationUnreadCountDTO getUnreadCount(Long userId) {
		if (userId == null) {
			return NotificationUnreadCountDTO.builder().unreadCount(0).unseenCount(0).build();
		}
		long unread = recipientMapper.countUnread(userId);
		long unseen = recipientMapper.countUnseen(userId);
		return NotificationUnreadCountDTO.builder()
				.unreadCount(unread)
				.unseenCount(unseen)
				.build();
	}

	@Override
	@Transactional
	public void dispatch(NotificationEvent event) {
		if (event == null || event.getRecipientUserIds() == null || event.getRecipientUserIds().isEmpty()) {
			return;
		}

		// Check idempotency if key is provided
		if (event.getIdempotencyKey() != null && !event.getIdempotencyKey().isBlank()) {
			Long existingCount = lambdaQuery()
					.eq(Notification::getIdempotencyKey, event.getIdempotencyKey())
					.count();
			if (existingCount != null && existingCount > 0) {
				log.debug("Notification with idempotency key {} already processed", event.getIdempotencyKey());
				return;
			}
		}

		// Filter recipients against preferences
		List<Long> eligibleRecipients = new ArrayList<>();
		for (Long recipientId : event.getRecipientUserIds()) {
			if (isDeliveryMuted(recipientId, event)) {
				log.debug("Notification muted for user {} on category {}", recipientId, event.getCategory());
				continue;
			}
			eligibleRecipients.add(recipientId);
		}

		if (eligibleRecipients.isEmpty()) {
			return;
		}

		// Serialize template parameters
		String paramsJson = "{}";
		if (event.getTemplateParams() != null && !event.getTemplateParams().isEmpty()) {
			try {
				paramsJson = objectMapper.writeValueAsString(event.getTemplateParams());
			} catch (JsonProcessingException e) {
				log.warn("Failed to serialize template params: {}", e.getMessage());
			}
		}

		// Create notification master record
		Notification notification = new Notification();
		notification.setNotificationType(event.getNotificationType() != null ? event.getNotificationType() : "general");
		notification.setCategory(event.getCategory() != null ? event.getCategory() : "SYSTEM");
		notification.setPriority(event.getPriority() != null ? event.getPriority() : "NORMAL");
		notification.setActorType(event.getActorType() != null ? event.getActorType() : "USER");
		notification.setActorId(event.getActorId());
		notification.setReferenceType(event.getReferenceType());
		notification.setReferenceId(event.getReferenceId());
		notification.setDeepLink(event.getDeepLink());
		notification.setTemplateKey(event.getTemplateKey() != null ? event.getTemplateKey() : "default");
		notification.setTemplateParams(paramsJson);
		notification.setDefaultDeliveryMode(event.getDefaultDeliveryMode() != null ? event.getDefaultDeliveryMode() : "IMMEDIATE");
		notification.setIdempotencyKey(event.getIdempotencyKey());
		super.save(notification);

		// Resolve rendered template title & body
		NotificationTemplateResolver.RenderedContent rendered = templateResolver.resolve(
				event.getTemplateKey(),
				event.getTemplateParams(),
				event.getDefaultTitle(),
				event.getDefaultBody()
		);

		// Insert recipient records
		for (Long recipientId : eligibleRecipients) {
			NotificationRecipient nr = new NotificationRecipient();
			nr.setNotificationId(notification.getId());
			nr.setRecipientUserId(recipientId);
			nr.setRenderedTitle(rendered.title());
			nr.setRenderedBody(rendered.body());
			nr.setIsSeen(false);
			nr.setIsRead(false);
			recipientMapper.insert(nr);
		}

		// Send push notifications via FCM
		Map<String, String> pushData = new HashMap<>();
		if (notification.getId() != null) {
			pushData.put("notificationId", String.valueOf(notification.getId()));
		}
		if (notification.getNotificationType() != null) {
			pushData.put("notificationType", notification.getNotificationType());
		}
		if (notification.getCategory() != null) {
			pushData.put("category", notification.getCategory());
		}
		if (notification.getPriority() != null) {
			pushData.put("priority", notification.getPriority());
		}
		if (event.getReferenceType() != null) {
			pushData.put("referenceType", event.getReferenceType());
		}
		if (event.getReferenceId() != null) {
			pushData.put("referenceId", String.valueOf(event.getReferenceId()));
		}
		if (event.getDeepLink() != null) {
			pushData.put("deepLink", event.getDeepLink());
		}

		try {
			pushNotificationService.sendPushToUsers(
					eligibleRecipients,
					rendered.title(),
					rendered.body(),
					pushData,
					notification.getCategory()
			);
		} catch (Exception e) {
			log.error("Failed to send push notification to recipients {}: {}", eligibleRecipients, e.getMessage());
		}
	}

	@Override
	public List<NotificationPreferenceDTO> getPreferences(Long userId) {
		if (userId == null) {
			return Collections.emptyList();
		}
		List<NotificationPreference> list = preferenceMapper.selectList(
				new LambdaQueryWrapper<NotificationPreference>().eq(NotificationPreference::getUserId, userId)
		);
		if (list == null || list.isEmpty()) {
			return Collections.emptyList();
		}
		return list.stream().map(p -> NotificationPreferenceDTO.builder()
				.category(p.getCategory())
				.channel(p.getChannel())
				.isEnabled(p.getIsEnabled())
				.quietHoursStart(p.getQuietHoursStart())
				.quietHoursEnd(p.getQuietHoursEnd())
				.build()
		).toList();
	}

	@Override
	@Transactional
	public void updatePreference(Long userId, NotificationPreferenceDTO dto) {
		if (userId == null || dto == null || dto.getCategory() == null) {
			throw new BusinessException("INVALID_ARGUMENT", "Category is required");
		}
		String channel = (dto.getChannel() != null) ? dto.getChannel() : "IN_APP";

		NotificationPreference pref = preferenceMapper.selectOne(
				new LambdaQueryWrapper<NotificationPreference>()
						.eq(NotificationPreference::getUserId, userId)
						.eq(NotificationPreference::getCategory, dto.getCategory())
						.eq(NotificationPreference::getChannel, channel)
		);

		if (pref == null) {
			pref = new NotificationPreference();
			pref.setUserId(userId);
			pref.setCategory(dto.getCategory());
			pref.setChannel(channel);
		}
		if (dto.getIsEnabled() != null) {
			pref.setIsEnabled(dto.getIsEnabled());
		}
		pref.setQuietHoursStart(dto.getQuietHoursStart());
		pref.setQuietHoursEnd(dto.getQuietHoursEnd());
		pref.setUpdateTime(LocalDateTime.now());

		if (pref.getId() == null) {
			preferenceMapper.insert(pref);
		} else {
			preferenceMapper.updateById(pref);
		}
	}

	@Override
	public NotificationPocketPreferenceDTO getPocketPreference(Long userId, Long pocketId) {
		if (userId == null || pocketId == null) {
			return NotificationPocketPreferenceDTO.builder().pocketId(pocketId).isMuted(false).build();
		}
		NotificationPocketPreference pref = pocketPreferenceMapper.selectOne(
				new LambdaQueryWrapper<NotificationPocketPreference>()
						.eq(NotificationPocketPreference::getUserId, userId)
						.eq(NotificationPocketPreference::getPocketId, pocketId)
		);
		if (pref == null) {
			return NotificationPocketPreferenceDTO.builder()
					.pocketId(pocketId)
					.isMuted(false)
					.muteChat(false)
					.muteTransactions(false)
					.build();
		}
		return NotificationPocketPreferenceDTO.builder()
				.pocketId(pref.getPocketId())
				.isMuted(pref.getIsMuted())
				.muteChat(pref.getMuteChat())
				.muteTransactions(pref.getMuteTransactions())
				.build();
	}

	@Override
	@Transactional
	public void updatePocketPreference(Long userId, Long pocketId, NotificationPocketPreferenceDTO dto) {
		if (userId == null || pocketId == null || dto == null) {
			throw new BusinessException("INVALID_ARGUMENT", "Pocket ID and payload required");
		}
		NotificationPocketPreference pref = pocketPreferenceMapper.selectOne(
				new LambdaQueryWrapper<NotificationPocketPreference>()
						.eq(NotificationPocketPreference::getUserId, userId)
						.eq(NotificationPocketPreference::getPocketId, pocketId)
		);
		if (pref == null) {
			pref = new NotificationPocketPreference();
			pref.setUserId(userId);
			pref.setPocketId(pocketId);
		}
		if (dto.getIsMuted() != null) {
			pref.setIsMuted(dto.getIsMuted());
		}
		if (dto.getMuteChat() != null) {
			pref.setMuteChat(dto.getMuteChat());
		}
		if (dto.getMuteTransactions() != null) {
			pref.setMuteTransactions(dto.getMuteTransactions());
		}
		pref.setUpdateTime(LocalDateTime.now());

		if (pref.getId() == null) {
			pocketPreferenceMapper.insert(pref);
		} else {
			pocketPreferenceMapper.updateById(pref);
		}
	}

	private boolean isDeliveryMuted(Long recipientId, NotificationEvent event) {
		// 1. Critical priority notifications (e.g. security alerts) are never muted
		if ("CRITICAL".equalsIgnoreCase(event.getPriority())) {
			return false;
		}

		// 2. Check pocket mute if notification is pocket-scoped
		if ("POCKET".equalsIgnoreCase(event.getReferenceType()) && event.getReferenceId() != null) {
			NotificationPocketPreference pocketPref = pocketPreferenceMapper.selectOne(
					new LambdaQueryWrapper<NotificationPocketPreference>()
							.eq(NotificationPocketPreference::getUserId, recipientId)
							.eq(NotificationPocketPreference::getPocketId, event.getReferenceId())
			);
			if (pocketPref != null) {
				if (Boolean.TRUE.equals(pocketPref.getIsMuted())) {
					return true;
				}
				if ("TRANSACTION".equalsIgnoreCase(event.getCategory()) && Boolean.TRUE.equals(pocketPref.getMuteTransactions())) {
					return true;
				}
				if ("CHAT".equalsIgnoreCase(event.getCategory()) && Boolean.TRUE.equals(pocketPref.getMuteChat())) {
					return true;
				}
			}
		}

		// 3. Check category preferences
		if (event.getCategory() != null) {
			NotificationPreference pref = preferenceMapper.selectOne(
					new LambdaQueryWrapper<NotificationPreference>()
							.eq(NotificationPreference::getUserId, recipientId)
							.eq(NotificationPreference::getCategory, event.getCategory())
							.eq(NotificationPreference::getChannel, "IN_APP")
			);
			if (pref != null && Boolean.FALSE.equals(pref.getIsEnabled())) {
				return true;
			}
		}
		return false;
	}
}
