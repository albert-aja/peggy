package com.peggy.business.event.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.event.entity.Event;

import java.util.List;

public interface EventService extends IService<Event> {

	List<Event> listByUserId(Long userId);

	List<Event> listByUserIdAndType(Long userId, String type);
}
