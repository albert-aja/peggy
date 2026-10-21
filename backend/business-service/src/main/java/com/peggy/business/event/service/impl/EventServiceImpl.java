package com.peggy.business.event.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.event.entity.Event;
import com.peggy.business.event.mapper.EventMapper;
import com.peggy.business.event.service.EventService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class EventServiceImpl extends ServiceImpl<EventMapper, Event> implements EventService {

	@Override
	public List<Event> listByUserId(Long userId) {
		return lambdaQuery().eq(Event::getUserId, userId).list();
	}

	@Override
	public List<Event> listByUserIdAndType(Long userId, String type) {
		return lambdaQuery()
				.eq(Event::getUserId, userId)
				.eq(Event::getType, type)
				.list();
	}
}
