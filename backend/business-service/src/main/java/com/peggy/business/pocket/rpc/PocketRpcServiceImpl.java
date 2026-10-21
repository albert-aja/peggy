package com.peggy.business.pocket.rpc;

import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.shared.dto.PocketDto;
import com.peggy.shared.rpc.PocketRpcService;
import lombok.RequiredArgsConstructor;
import org.apache.dubbo.config.annotation.DubboService;

/**
 * Dubbo provider exposing pocket lookups to other services.
 */
@DubboService
@RequiredArgsConstructor
public class PocketRpcServiceImpl implements PocketRpcService {

	private final PocketService pocketService;
	private final PocketConverter pocketConverter;

	@Override
	public PocketDto getPocketById(Long id) {
		Pocket entity = pocketService.getById(id);
		if (entity == null) {
			return null;
		}
		return new PocketDto(entity.getId(), entity.getUserId(), entity.getName(), entity.getBalance());
	}
}
