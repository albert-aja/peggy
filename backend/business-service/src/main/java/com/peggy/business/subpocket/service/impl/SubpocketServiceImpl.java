package com.peggy.business.subpocket.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.subpocket.entity.Subpocket;
import com.peggy.business.subpocket.mapper.SubpocketMapper;
import com.peggy.business.subpocket.service.SubpocketService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class SubpocketServiceImpl
		extends ServiceImpl<SubpocketMapper, Subpocket>
		implements SubpocketService {

	@Override
	public List<Subpocket> listByPocketId(Long pocketId) {
		return lambdaQuery().eq(Subpocket::getPocketId, pocketId).list();
	}
}
