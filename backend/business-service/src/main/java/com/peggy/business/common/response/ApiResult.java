package com.peggy.business.common.response;

import com.peggy.shared.dto.BaseResponse;

/**
 * Placeholder helper for building {@link BaseResponse} instances with business-service specific defaults.
 */
public final class ApiResult {

	private ApiResult() {
	}

	public static <T> BaseResponse<T> ok(T data) {
		return BaseResponse.ok(data);
	}

	public static <T> BaseResponse<T> fail(String message) {
		return BaseResponse.error(message);
	}
}
