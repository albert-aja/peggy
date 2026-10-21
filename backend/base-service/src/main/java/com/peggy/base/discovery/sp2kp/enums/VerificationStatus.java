package com.peggy.base.discovery.sp2kp.enums;

/**
 * Outcome classification for endpoint verification.
 */
public enum VerificationStatus {
	UNVERIFIED,
	VERIFIED_SUCCESS,
	VERIFIED_EMPTY,
	METHOD_MISMATCH,
	VALIDATION_ERROR,
	AUTH_REQUIRED,
	FORBIDDEN,
	NOT_FOUND,
	RATE_LIMITED,
	SERVER_ERROR,
	UNKNOWN
}
