package com.peggy.business.marketfeed.service.impl;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.infrastructure.cache.RedisKeyConstants;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.marketfeed.config.MarketFeedProperties;
import com.peggy.business.marketfeed.dto.MarketExchangeRatesDTO;
import com.peggy.business.marketfeed.dto.MarketFeedSyncResultDTO;
import com.peggy.business.marketfeed.service.MarketFeedService;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.service.ExecutionLogService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.TimeUnit;

@Slf4j
@Service
@RequiredArgsConstructor
public class MarketFeedServiceImpl implements MarketFeedService {

	private final RedisService redisService;
	private final ExecutionLogService executionLogService;
	private final MarketFeedProperties properties;
	private final ObjectMapper objectMapper;

	private static final DateTimeFormatter KEY_FMT = DateTimeFormatter.ofPattern("yyyyMMddHHmm");

	// Baseline fallback rates relative to USD (ensures 100% offline uptime & zero hard failures)
	private static final Map<String, BigDecimal> BASELINE_USD_RATES = Map.of(
			"USD", BigDecimal.valueOf(1.0),
			"IDR", BigDecimal.valueOf(15850.00),
			"EUR", BigDecimal.valueOf(0.92),
			"SGD", BigDecimal.valueOf(1.34),
			"MYR", BigDecimal.valueOf(4.42),
			"GBP", BigDecimal.valueOf(0.79),
			"JPY", BigDecimal.valueOf(154.20),
			"AUD", BigDecimal.valueOf(1.52)
	);

	@Override
	public MarketExchangeRatesDTO getExchangeRates(String base) {
		String baseCurrency = (base == null || base.trim().isEmpty()) ? "USD" : base.trim().toUpperCase();
		String cacheKey = String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, baseCurrency);

		// 1. Redis Cache lookup
		try {
			Object cachedVal = redisService.get(cacheKey);
			if (cachedVal != null) {
				String jsonString = cachedVal.toString();
				MarketExchangeRatesDTO dto = objectMapper.readValue(jsonString, MarketExchangeRatesDTO.class);
				dto.setCached(true);
				return dto;
			}
		} catch (Exception e) {
			log.warn("Redis read failed for exchange rates cacheKey={}: {}", cacheKey, e.getMessage());
		}

		// 2. Live remote pull
		try {
			MarketExchangeRatesDTO liveDto = fetchLiveExchangeRates(baseCurrency);
			cacheExchangeRates(cacheKey, liveDto, properties.getCacheTtlHours(), TimeUnit.HOURS);
			liveDto.setCached(false);
			return liveDto;
		} catch (Exception e) {
			log.warn("Failed to fetch live exchange rates for {}: {}. Triggering resilient fallback.", baseCurrency, e.getMessage());
		}

		// 3. Resilient deterministic fallback
		MarketExchangeRatesDTO fallbackDto = generateFallbackRates(baseCurrency);
		cacheExchangeRates(cacheKey, fallbackDto, 1, TimeUnit.HOURS);
		fallbackDto.setCached(false);
		return fallbackDto;
	}

	@Override
	public MarketFeedSyncResultDTO syncAllMarketFeeds() {
		long start = System.currentTimeMillis();
		LocalDateTime now = LocalDateTime.now(ZoneOffset.UTC);
		String executionKey = "market-feed-sync-" + now.format(KEY_FMT);

		List<String> updated = new ArrayList<>();
		List<String> failed = new ArrayList<>();
		List<String> currencies = properties.getSupportedCurrencies();

		log.info("Starting scheduled market feed sync for {} currencies: {}", currencies.size(), currencies);

		for (String curr : currencies) {
			String currUpper = curr.toUpperCase();
			String cacheKey = String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, currUpper);
			try {
				MarketExchangeRatesDTO rates = fetchLiveExchangeRates(currUpper);
				cacheExchangeRates(cacheKey, rates, properties.getCacheTtlHours(), TimeUnit.HOURS);
				updated.add(currUpper);
			} catch (Exception e) {
				log.warn("Scheduled market feed pull failed for {}: {}. Populating fallback cache.", currUpper, e.getMessage());
				try {
					MarketExchangeRatesDTO fallback = generateFallbackRates(currUpper);
					cacheExchangeRates(cacheKey, fallback, 1, TimeUnit.HOURS);
					failed.add(currUpper);
				} catch (Exception fallbackErr) {
					log.error("Failed even fallback caching for {}", currUpper, fallbackErr);
				}
			}
		}

		long duration = System.currentTimeMillis() - start;
		String status = failed.isEmpty() ? "success" : (updated.isEmpty() ? "failed" : "partial");

		// Record execution log audit
		try {
			ExecutionLog audit = new ExecutionLog();
			audit.setUserId(0L); // System Scheduler
			audit.setExecutionType("market_feed");
			audit.setReferenceId(0L);
			audit.setExecutionKey(executionKey);
			audit.setStatus(status);
			Map<String, Object> meta = Map.of(
					"updatedCount", updated.size(),
					"failedCount", failed.size(),
					"durationMs", duration,
					"updatedCurrencies", updated,
					"failedCurrencies", failed
			);
			audit.setMetadata(objectMapper.writeValueAsString(meta));
			audit.setExecutedAt(now);
			executionLogService.save(audit);
		} catch (Exception e) {
			log.error("Failed to persist market feed execution log for key={}", executionKey, e);
		}

		return MarketFeedSyncResultDTO.builder()
				.status(status)
				.executionKey(executionKey)
				.currenciesUpdated(updated.size())
				.updatedCurrencies(updated)
				.failedCurrencies(failed)
				.durationMs(duration)
				.provider("Open Exchange / Peggy Fallback Engine")
				.timestamp(now.toString())
				.message(String.format("Synchronized %d/%d currencies in %d ms", updated.size(), currencies.size(), duration))
				.build();
	}

	@Override
	public Map<String, Object> getSchedulerStatus() {
		Map<String, Object> status = new LinkedHashMap<>();
		status.put("schedulerEnabled", properties.isEnabled());
		status.put("cronExpression", properties.getCron());
		status.put("supportedCurrencies", properties.getSupportedCurrencies());

		List<String> cachedCurrencies = new ArrayList<>();
		for (String c : properties.getSupportedCurrencies()) {
			String key = String.format(RedisKeyConstants.EXCHANGE_RATES_CACHE, c.toUpperCase());
			if (redisService.exists(key)) {
				cachedCurrencies.add(c.toUpperCase());
			}
		}
		status.put("cachedCurrencies", cachedCurrencies);
		status.put("cachedRatio", String.format("%d/%d", cachedCurrencies.size(), properties.getSupportedCurrencies().size()));
		status.put("timestamp", Instant.now().toString());
		return status;
	}

	private MarketExchangeRatesDTO fetchLiveExchangeRates(String base) throws Exception {
		String targetUrl = properties.getOpenExchangeUrl() + base;
		HttpClient client = HttpClient.newBuilder()
				.connectTimeout(Duration.ofSeconds(properties.getTimeoutSeconds()))
				.followRedirects(HttpClient.Redirect.NORMAL)
				.build();

		HttpRequest request = HttpRequest.newBuilder()
				.uri(URI.create(targetUrl))
				.timeout(Duration.ofSeconds(properties.getTimeoutSeconds()))
				.header("Accept", "application/json")
				.header("User-Agent", "Peggy-MarketFeedScheduler/1.0")
				.GET()
				.build();

		HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
		if (response.statusCode() != 200) {
			throw new IllegalStateException("HTTP " + response.statusCode() + " received from " + targetUrl);
		}

		JsonNode root = objectMapper.readTree(response.body());
		JsonNode ratesNode = root.path("rates");
		if (ratesNode.isMissingNode() || !ratesNode.isObject()) {
			throw new IllegalStateException("Invalid rates format in payload: " + response.body());
		}

		Map<String, BigDecimal> rates = new HashMap<>();
		Iterator<Map.Entry<String, JsonNode>> fields = ratesNode.fields();
		while (fields.hasNext()) {
			Map.Entry<String, JsonNode> entry = fields.next();
			if (entry.getValue().isNumber()) {
				rates.put(entry.getKey(), BigDecimal.valueOf(entry.getValue().asDouble()));
			}
		}

		String timeLastUpdate = root.path("time_last_update_utc").asText(Instant.now().toString());

		return MarketExchangeRatesDTO.builder()
				.baseCurrency(base)
				.rates(rates)
				.lastUpdated(timeLastUpdate)
				.provider("Open Exchange API (Live Feed)")
				.cached(false)
				.build();
	}

	private MarketExchangeRatesDTO generateFallbackRates(String base) {
		BigDecimal baseInUsd = BASELINE_USD_RATES.getOrDefault(base, BigDecimal.ONE);
		Map<String, BigDecimal> calculatedRates = new HashMap<>();

		for (Map.Entry<String, BigDecimal> entry : BASELINE_USD_RATES.entrySet()) {
			String target = entry.getKey();
			BigDecimal targetInUsd = entry.getValue();
			BigDecimal crossRate = targetInUsd.divide(baseInUsd, 8, RoundingMode.HALF_UP);
			calculatedRates.put(target, crossRate);
		}

		return MarketExchangeRatesDTO.builder()
				.baseCurrency(base)
				.rates(calculatedRates)
				.lastUpdated(Instant.now().toString())
				.provider("Peggy Market Engine (Curated Offline Baseline)")
				.cached(false)
				.build();
	}

	private void cacheExchangeRates(String cacheKey, MarketExchangeRatesDTO dto, long timeout, TimeUnit unit) {
		try {
			String json = objectMapper.writeValueAsString(dto);
			redisService.setWithTtl(cacheKey, json, timeout, unit);
		} catch (Exception e) {
			log.warn("Failed to write exchange rates to Redis cacheKey={}: {}", cacheKey, e.getMessage());
		}
	}
}
