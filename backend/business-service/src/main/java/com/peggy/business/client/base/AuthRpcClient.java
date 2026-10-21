package com.peggy.business.client.base;

import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;
import com.peggy.shared.rpc.AuthRpcService;
import org.apache.dubbo.config.annotation.DubboReference;
import org.springframework.stereotype.Component;

/**
 * Dubbo consumer wrapper for {@link AuthRpcService}, exposed by base-service.
 */
@Component
public class AuthRpcClient {

	@DubboReference
	private AuthRpcService authRpcService;

	public AuthResponse login(AuthRequest request) {
		return authRpcService.login(request);
	}
}
