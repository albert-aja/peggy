package com.peggy.business.infrastructure.telemetry.sla;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * Authoritative target services for synthetic SLA health probing.
 */
@Getter
@RequiredArgsConstructor
public enum SlaTarget {
	GATEWAY("API Gateway", "http://localhost:8080/actuator/health", "Reverse proxy, rate limiter & auth boundary"),
	BUSINESS_SERVICE("Business Microservice", "http://localhost:8082/actuator/health", "Transactional ledger, pockets & accounting core"),
	REDIS("Redis Distributed Cache", "localhost:6379", "Distributed lock, cache visualizer & presence store"),
	SUPABASE("Supabase PostgreSQL", "localhost:5432/peggy_business", "Managed relational master store & audit trail");

	private final String displayName;
	private final String defaultEndpoint;
	private final String description;
}
