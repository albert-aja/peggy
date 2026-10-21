package com.peggy.business.notification.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.notification.dto.*;
import com.peggy.business.notification.entity.Notification;

import java.util.List;

/**
 * Service contract for notification creation, recipient state, and preference management.
 */
public interface NotificationService extends IService<Notification> {

	List<Notification> listByUserId(Long userId);

	List<NotificationDTO> listDetailedByUserId(Long userId, String category, Boolean isRead, int page, int size);

	Notification markAsRead(Long userId, Long id);

	void markAllAsRead(Long userId);

	void markAsSeen(Long userId, List<Long> notificationIds);

	NotificationUnreadCountDTO getUnreadCount(Long userId);

	void dispatch(NotificationEvent event);

	List<NotificationPreferenceDTO> getPreferences(Long userId);

	void updatePreference(Long userId, NotificationPreferenceDTO dto);

	NotificationPocketPreferenceDTO getPocketPreference(Long userId, Long pocketId);

	void updatePocketPreference(Long userId, Long pocketId, NotificationPocketPreferenceDTO dto);
}
