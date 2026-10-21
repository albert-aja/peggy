package com.peggy.base.common.exception;

import com.peggy.shared.dto.BaseResponse;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * Placeholder global exception handler. Extend with real error mapping later.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

	@ExceptionHandler(BusinessException.class)
	public BaseResponse<Void> handleBusinessException(BusinessException ex) {
		return BaseResponse.error(ex.getMessage());
	}

	@ExceptionHandler(Exception.class)
	public BaseResponse<Void> handleException(Exception ex) {
		return BaseResponse.error(ex.getMessage());
	}
}
