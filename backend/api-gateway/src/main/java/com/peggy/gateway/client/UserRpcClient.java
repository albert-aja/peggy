package com.peggy.gateway.client;

import com.peggy.shared.dto.UserDto;
import com.peggy.shared.rpc.UserRpcService;
import org.apache.dubbo.config.annotation.DubboReference;
import org.springframework.stereotype.Component;

/**
 * Dubbo consumer wrapper for {@link UserRpcService}, exposed by base-service.
 */
@Component
public class UserRpcClient {

	@DubboReference
	private UserRpcService userRpcService;

	public UserDto getUserById(Long id) {
		return userRpcService.getUserById(id);
	}
}
