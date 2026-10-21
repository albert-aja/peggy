package com.peggy.gateway.client;

import com.peggy.shared.dto.PocketDto;
import com.peggy.shared.rpc.PocketRpcService;
import org.apache.dubbo.config.annotation.DubboReference;
import org.springframework.stereotype.Component;

/**
 * Dubbo consumer wrapper for {@link PocketRpcService}, exposed by business-service.
 */
@Component
public class PocketRpcClient {

	@DubboReference
	private PocketRpcService pocketRpcService;

	public PocketDto getPocketById(Long id) {
		return pocketRpcService.getPocketById(id);
	}
}
