package com.peggy.base.user.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.user.entity.User;
import com.peggy.base.user.mapper.UserMapper;
import com.peggy.base.user.service.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

/**
 * Default implementation of {@link UserService}.
 */
@Service
@RequiredArgsConstructor
public class UserServiceImpl extends ServiceImpl<UserMapper, User> implements UserService {

	private final PasswordEncoder passwordEncoder;

	@Override
	public User getByEmail(String email) {
		return lambdaQuery().eq(User::getEmail, email).one();
	}

	@Override
	public User createWithEmail(String email) {
		User user = new User();
		user.setEmail(email);
		user.setBiometricEnabled(false);
		save(user);
		return user;
	}

	@Override
	public void updatePin(Long userId, String rawPin) {
		User user = new User();
		user.setId(userId);
		user.setPinHash(passwordEncoder.encode(rawPin));
		updateById(user);
	}

	@Override
	public boolean verifyPin(Long userId, String rawPin) {
		User user = getById(userId);
		return user != null && user.getPinHash() != null && passwordEncoder.matches(rawPin, user.getPinHash());
	}

	@Override
	public void touchLastLogin(Long userId) {
		User user = new User();
		user.setId(userId);
		user.setLastLoginAt(LocalDateTime.now());
		updateById(user);
	}
}

