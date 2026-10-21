package com.peggy.base.masterdata.client;

import com.peggy.shared.dto.BaseResponse;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;

import java.util.Map;

/**
 * OpenFeign client for creating pockets in business-service upon institution approval.
 */
@FeignClient(name = "business-service", url = "${business-service.url:http://localhost:8082}", path = "/api/pockets")
public interface BusinessPocketClient {

	@PostMapping
	BaseResponse<Map<String, Object>> createPocket(
			@RequestHeader("X-User-Id") String userId,
			@RequestBody Map<String, Object> pocketData
	);
}
