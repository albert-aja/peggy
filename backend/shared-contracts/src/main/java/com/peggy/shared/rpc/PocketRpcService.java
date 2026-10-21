package com.peggy.shared.rpc;

import com.peggy.shared.dto.PocketDto;

/**
 * Dubbo RPC contract exposed by business-service, consumed by api-gateway.
 */
public interface PocketRpcService {

	PocketDto getPocketById(Long id);
}
