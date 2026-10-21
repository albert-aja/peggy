package com.peggy.business.client.base;

import com.peggy.shared.dto.AuthRequest;
import com.peggy.shared.dto.AuthResponse;
import com.peggy.shared.dto.BaseResponse;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;

/**
 * Feign client used by business-service to call base-service auth endpoints.
 */
@FeignClient(name = "base-service", path = "/api/auth")
public interface AuthClient {

	@PostMapping("/login")
	BaseResponse<AuthResponse> login(@RequestBody AuthRequest request);
}
