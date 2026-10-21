package com.peggy.shared.rpc;

import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;

/**
 * Dubbo RPC contract exposed by base-service, consumed by business-service and api-gateway.
 * Plain Java interface - no Dubbo/Spring annotations belong here, only on the
 * {@code @DubboService} implementation and {@code @DubboReference} injection points.
 */
public interface AuthRpcService {

	AuthResponse login(AuthRequest request);
}
