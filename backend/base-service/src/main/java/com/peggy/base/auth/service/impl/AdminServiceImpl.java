package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.auth.entity.Admin;
import com.peggy.base.auth.mapper.AdminMapper;
import com.peggy.base.auth.service.AdminService;
import org.springframework.stereotype.Service;

/**
 * Default implementation of {@link AdminService}.
 */
@Service
public class AdminServiceImpl extends ServiceImpl<AdminMapper, Admin> implements AdminService {

	@Override
	public Admin getActiveByUsername(String username) {
		return lambdaQuery()
				.eq(Admin::getUsername, username)
				.eq(Admin::getIsActive, true)
				.one();
	}
}
