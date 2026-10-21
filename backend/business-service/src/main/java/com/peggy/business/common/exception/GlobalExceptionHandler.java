package com.peggy.business.common.exception;

import com.peggy.shared.dto.BaseResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * Global exception handler providing uniform error responses across business-service.
 */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

	@ExceptionHandler(BusinessException.class)
	public BaseResponse<Void> handleBusinessException(BusinessException ex) {
		log.warn("Business rule violation [{}]: {}", ex.getCode(), ex.getMessage());
		return BaseResponse.error(ex.getMessage());
	}

	@ExceptionHandler(MethodArgumentNotValidException.class)
	public BaseResponse<Void> handleValidationException(MethodArgumentNotValidException ex) {
		String msg = ex.getBindingResult().getFieldErrors().stream()
				.map(f -> f.getField() + ": " + f.getDefaultMessage())
				.findFirst()
				.orElse("Validation failed");
		log.warn("Validation error: {}", msg);
		return BaseResponse.error(msg);
	}

	@ExceptionHandler(DataIntegrityViolationException.class)
	public BaseResponse<Void> handleDataIntegrityViolation(DataIntegrityViolationException ex) {
		log.error("Database integrity violation: {}", ex.getMessage());
		return BaseResponse.error("Database constraint violation");
	}

	@ExceptionHandler(Exception.class)
	public BaseResponse<Void> handleException(Exception ex) {
		log.error("Unhandled exception: {}", ex.getMessage(), ex);
		return BaseResponse.error(ex.getMessage() != null ? ex.getMessage() : "An unexpected error occurred");
	}
}
