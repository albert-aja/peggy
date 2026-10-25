package com.peggy.business.infrastructure.cache;

/**
 * Centralized Redis key naming for business-service.
 */
public final class RedisKeyConstants {

	private RedisKeyConstants() {
	}

	public static final String TRANSACTION_CACHE = "CACHE:TRANSACTION:%s";
	public static final String DASHBOARD_AGGREGATION = "CACHE:DASHBOARD:%s";
	public static final String IDEMPOTENCY_KEY = "IDEMPOTENCY:TX:%s:%s";
	public static final String IDEMPOTENCY_LOCK = "IDEMPOTENCY:LOCK:%s:%s";
	public static final String POCKET_CACHE = "CACHE:POCKET:%s";
	public static final String USER_POCKETS_CACHE = "CACHE:USER_POCKETS:%s";
	public static final String EXCHANGE_RATES_CACHE = "CACHE:RATES:%s";
	public static final String COMMODITY_PRICE_CACHE = "CACHE:COMMODITY:%s:%s";
	public static final String SYNC_BATCH_LOCK = "SYNC:BATCH:LOCK:%s";
}
