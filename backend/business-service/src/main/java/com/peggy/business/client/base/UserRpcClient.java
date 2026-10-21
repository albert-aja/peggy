package com.peggy.business.client.base;

import com.peggy.shared.dto.UserDto;
import com.peggy.shared.rpc.UserRpcService;
import org.apache.dubbo.config.annotation.DubboReference;
import org.springframework.stereotype.Component;

/**
 * Dubbo consumer wrapper for {@link UserRpcService}, exposed by base-service.
 */
@Component
public class UserRpcClient {

	@DubboReference(check = false)
	private UserRpcService userRpcService;

	public void setUserRpcService(UserRpcService userRpcService) {
		this.userRpcService = userRpcService;
	}

	public UserDto getUserById(Long id) {
		if (userRpcService == null) {
			return null;
		}
		try {
			return userRpcService.getUserById(id);
		} catch (Exception e) {
			return null;
		}
	}
}
