package com.peggy.business.recurring.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.recurring.entity.InterestSource;
import com.peggy.business.recurring.mapper.InterestSourceMapper;
import com.peggy.business.recurring.service.InterestSourceService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class InterestSourceServiceImpl extends ServiceImpl<InterestSourceMapper, InterestSource> implements InterestSourceService {

	@Override
	public List<InterestSource> listByUserId(Long userId) {
		return lambdaQuery().eq(InterestSource::getUserId, userId).list();
	}

	@Override
	public List<InterestSource> listDue(LocalDateTime now) {
		return lambdaQuery()
				.eq(InterestSource::getIsActive, true)
				.le(InterestSource::getNextExecutionAt, now)
				.list();
	}
}
