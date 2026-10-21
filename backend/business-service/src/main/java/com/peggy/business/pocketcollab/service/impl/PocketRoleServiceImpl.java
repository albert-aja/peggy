package com.peggy.business.pocketcollab.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.mapper.PocketRoleMapper;
import com.peggy.business.pocketcollab.service.PocketRoleService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class PocketRoleServiceImpl
		extends ServiceImpl<PocketRoleMapper, PocketRole>
		implements PocketRoleService {

	@Override
	public List<PocketRole> listByPocketId(Long pocketId) {
		return lambdaQuery().eq(PocketRole::getPocketId, pocketId).list();
	}
}
