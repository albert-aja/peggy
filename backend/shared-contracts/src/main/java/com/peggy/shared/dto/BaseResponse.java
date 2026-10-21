package com.peggy.shared.dto;

/**
 * Generic envelope used by services when returning data across module boundaries.
 *
 * @param <T> payload type
 */
public class BaseResponse<T> {

	private boolean success;
	private String message;
	private T data;

	public BaseResponse() {
	}

	public BaseResponse(boolean success, String message, T data) {
		this.success = success;
		this.message = message;
		this.data = data;
	}

	public static <T> BaseResponse<T> ok(T data) {
		return new BaseResponse<>(true, null, data);
	}

	public static <T> BaseResponse<T> error(String message) {
		return new BaseResponse<>(false, message, null);
	}

	public boolean isSuccess() {
		return success;
	}

	public void setSuccess(boolean success) {
		this.success = success;
	}

	public String getMessage() {
		return message;
	}

	public void setMessage(String message) {
		this.message = message;
	}

	public T getData() {
		return data;
	}

	public void setData(T data) {
		this.data = data;
	}
}
