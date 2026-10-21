package com.peggy.base.user.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.user.entity.User;

/**
 * Service contract for {@code User}.
 */
public interface UserService extends IService<User> {

	User getByEmail(String email);

	/**
	 * Creates a new user profile with the given email (no PIN set yet).
	 */
	User createWithEmail(String email);

	/**
	 * Hashes and persists a new app-unlock PIN for the given user.
	 */
	void updatePin(Long userId, String rawPin);

	/**
	 * Verifies a raw PIN against the stored hash. Returns {@code false} if no PIN is set.
	 */
	boolean verifyPin(Long userId, String rawPin);

	void touchLastLogin(Long userId);
}
