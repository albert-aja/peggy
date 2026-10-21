package com.peggy.business.client.base;

import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

/**
 * Feign client used by business-service to call base-service user endpoints.
 */
@FeignClient(name = "base-service", path = "/api/users")
public interface UserClient {

	@GetMapping("/{id}")
	BaseResponse<UserDto> getById(@PathVariable("id") Long id);
}
