package com.peggy.business.recurring.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.recurring.entity.InterestSource;

import java.time.LocalDateTime;
import java.util.List;

public interface InterestSourceService extends IService<InterestSource> {

	List<InterestSource> listByUserId(Long userId);

	List<InterestSource> listDue(LocalDateTime now);
}
