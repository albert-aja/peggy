package com.peggy.base.discovery.sp2kp.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Configuration;

/**
 * Configuration properties for the SP2KP API endpoint discovery crawler.
 */
@Data
@Configuration
@ConfigurationProperties(prefix = "sp2kp.discovery")
public class Sp2kpDiscoveryProperties {

	/**
	 * Master switch for discovery crawler functionality.
	 */
	private boolean enabled = true;

	/**
	 * Public SP2KP frontend base URL.
	 */
	private String baseUrl = "https://sp2kp.kemendag.go.id";

	/**
	 * Expected reporting API host.
	 */
	private String apiHost = "api-sp2kp.kemendag.go.id";

	/**
	 * Target API prefix for SP2KP reporting endpoints.
	 */
	private String apiPrefix = "/report/api/";

	/**
	 * HTTP connection timeout in milliseconds.
	 */
	private int connectTimeoutMs = 10000;

	/**
	 * HTTP read / response timeout in milliseconds.
	 */
	private int readTimeoutMs = 30000;

	/**
	 * Whether scheduled background crawling is enabled.
	 */
	private boolean scheduleEnabled = false;

	/**
	 * Minimum delay between consecutive outgoing requests in milliseconds.
	 */
	private long requestDelayMs = 1000;

	/**
	 * Maximum number of validation requests permitted per execution run.
	 */
	private int maxValidationRequests = 10;

	/**
	 * Whether active HTTP validation probing of unverified endpoints is permitted.
	 * Default is strictly FALSE.
	 */
	private boolean activeValidationEnabled = false;

	/**
	 * Whether candidate generation is enabled. Default is FALSE.
	 */
	private boolean candidateGenerationEnabled = false;

	/**
	 * Maximum permitted response size in bytes before truncation (default 10MB).
	 */
	private long maxResponseSizeBytes = 10 * 1024 * 1024L;

	/**
	 * Number of consecutive missing crawls before an endpoint is marked MISSING or DEPRECATED.
	 */
	private int consecutiveMissingThreshold = 3;

	/**
	 * User agent string used for respectful HTTP requests.
	 */
	private String userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36 PeggyDiscoveryBot/1.0";
}
