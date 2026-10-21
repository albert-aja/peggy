package com.peggy.base.auth.rpc;

import com.peggy.base.auth.service.AuthenticationService;
import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;
import com.peggy.shared.rpc.AuthRpcService;
import lombok.RequiredArgsConstructor;
import org.apache.dubbo.config.annotation.DubboService;

/**
 * Dubbo provider exposing user-login capability to other services.
 */
@DubboService
@RequiredArgsConstructor
public class AuthRpcServiceImpl implements AuthRpcService {

	private final AuthenticationService authenticationService;

	@Override
	public AuthResponse login(AuthRequest request) {
		return authenticationService.userLogin(request);
	}
}
