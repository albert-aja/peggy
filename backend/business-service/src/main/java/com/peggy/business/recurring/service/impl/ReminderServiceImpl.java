package com.peggy.business.recurring.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.recurring.entity.Reminder;
import com.peggy.business.recurring.mapper.ReminderMapper;
import com.peggy.business.recurring.service.ReminderService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class ReminderServiceImpl extends ServiceImpl<ReminderMapper, Reminder> implements ReminderService {

	@Override
	public List<Reminder> listByUserId(Long userId) {
		return lambdaQuery().eq(Reminder::getUserId, userId).list();
	}

	@Override
	public List<Reminder> listDue(LocalDateTime now) {
		return lambdaQuery()
				.eq(Reminder::getIsTriggered, false)
				.le(Reminder::getRemindAt, now)
				.list();
	}
}
