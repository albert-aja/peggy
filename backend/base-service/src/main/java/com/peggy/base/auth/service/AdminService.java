package com.peggy.base.auth.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.auth.entity.Admin;

/**
 * Service contract for {@code Admin}.
 */
public interface AdminService extends IService<Admin> {

	/**
	 * Finds an active admin by username.
	 *
	 * @return the admin, or {@code null} if none found or inactive
	 */
	Admin getActiveByUsername(String username);
}
