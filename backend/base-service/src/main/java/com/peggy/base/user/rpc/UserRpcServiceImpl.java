package com.peggy.base.user.rpc;

import com.peggy.base.user.entity.User;
import com.peggy.base.user.service.UserService;
import com.peggy.shared.dto.UserDto;
import com.peggy.shared.rpc.UserRpcService;
import lombok.RequiredArgsConstructor;
import org.apache.dubbo.config.annotation.DubboService;

/**
 * Dubbo provider exposing user lookups to other services.
 */
@DubboService
@RequiredArgsConstructor
public class UserRpcServiceImpl implements UserRpcService {

	private final UserService userService;

	@Override
	public UserDto getUserById(Long id) {
		User user = userService.getById(id);
		if (user == null) {
			return null;
		}
		return new UserDto(user.getId(), user.getEmail(), user.getBiometricEnabled());
	}
}

