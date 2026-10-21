package com.peggy.shared.rpc;

import com.peggy.shared.dto.UserDto;

/**
 * Dubbo RPC contract exposed by base-service, consumed by business-service and api-gateway.
 */
public interface UserRpcService {

	UserDto getUserById(Long id);
}
