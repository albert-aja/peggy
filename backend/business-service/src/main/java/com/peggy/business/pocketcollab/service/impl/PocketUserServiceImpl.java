package com.peggy.business.pocketcollab.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.business.pocketcollab.service.PocketUserService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class PocketUserServiceImpl
		extends ServiceImpl<PocketUserMapper, PocketUser>
		implements PocketUserService {

	@Override
	public List<PocketUser> listByPocketId(Long pocketId) {
		return lambdaQuery().eq(PocketUser::getPocketId, pocketId).list();
	}

	@Override
	public List<PocketUser> listByUserId(Long userId) {
		return lambdaQuery().eq(PocketUser::getUserId, userId).list();
	}
}
