package com.peggy.base.auth.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.auth.entity.Auth;

/**
 * Service contract for {@code Auth}.
 */
public interface AuthService extends IService<Auth> {

	/**
	 * Finds login credentials by username.
	 *
	 * @return the credentials, or {@code null} if none found
	 */
	Auth getByUsername(String username);
}
