package com.peggy.business.recurring.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.recurring.entity.Reminder;

import java.time.LocalDateTime;
import java.util.List;

public interface ReminderService extends IService<Reminder> {

	List<Reminder> listByUserId(Long userId);

	/**
	 * Untriggered reminders due at or before {@code now} - used by the scheduler.
	 */
	List<Reminder> listDue(LocalDateTime now);
}
