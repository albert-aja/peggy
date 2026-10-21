package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.auth.entity.Auth;
import com.peggy.base.auth.mapper.AuthMapper;
import com.peggy.base.auth.service.AuthService;
import org.springframework.stereotype.Service;

/**
 * Default implementation of {@link AuthService}.
 */
@Service
public class AuthServiceImpl extends ServiceImpl<AuthMapper, Auth> implements AuthService {

	@Override
	public Auth getByUsername(String username) {
		return lambdaQuery()
				.eq(Auth::getUsername, username)
				.one();
	}
}
