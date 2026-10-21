package com.peggy.business.common.exception;

/**
 * Business rule violation. Placeholder for future error-code driven exceptions.
 */
public class BusinessException extends RuntimeException {

	private final String code;

	public BusinessException(String code, String message) {
		super(message);
		this.code = code;
	}

	public String getCode() {
		return code;
	}
}
