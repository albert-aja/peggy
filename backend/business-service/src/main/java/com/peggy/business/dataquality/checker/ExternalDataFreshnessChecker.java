package com.peggy.business.dataquality.checker;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.dataquality.dto.DataQualityFindingDTO;
import com.peggy.business.dataquality.dto.ExternalDataHealthDTO;
import com.peggy.business.recurring.entity.ExecutionLog;
import com.peggy.business.recurring.mapper.ExecutionLogMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

import java.sql.Date;
import java.sql.Timestamp;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.*;

/**
 * Monitors external ingestion freshness, provider outages, and dataset staleness
 * for FX currency market rates and daily commodity prices.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class ExternalDataFreshnessChecker implements DataQualityChecker {

	private final ExecutionLogMapper executionLogMapper;
	private final ObjectMapper objectMapper;

	@Autowired(required = false)
	private JdbcTemplate jdbcTemplate;

	private static final double FX_FRESHNESS_THRESHOLD_HOURS = 24.0;
	private static final double COMMODITY_FRESHNESS_THRESHOLD_HOURS = 48.0;

	@Override
	public String getCheckCode() {
		return "EXTERNAL_DATA_FRESHNESS";
	}

	@Override
	public String getDescription() {
		return "Evaluates freshness, ingestion timeliness, and dataset coverage for FX exchange rates and commodity prices.";
	}

	@Override
	public List<DataQualityFindingDTO> runCheck(String scopeType, Long scopeId, Long userId) {
		List<DataQualityFindingDTO> findings = new ArrayList<>();

		// External data feeds are system-level
		if (userId != null && !"SYSTEM".equalsIgnoreCase(scopeType)) {
			return findings;
		}

		List<ExternalDataHealthDTO> healthList = checkAllHealth();
		for (ExternalDataHealthDTO health : healthList) {
			if ("STALE".equalsIgnoreCase(health.getStatus()) || "EMPTY".equalsIgnoreCase(health.getStatus()) || "WARNING".equalsIgnoreCase(health.getStatus())) {
				String issueCode = "FX_RATES".equalsIgnoreCase(health.getCategory())
						? "FEED_FX_RATES_STALE"
						: "FEED_COMMODITY_PRICES_STALE";

				String dedup = "FEED_STALE_" + health.getCategory();
				findings.add(DataQualityFindingDTO.builder()
						.issueCode(issueCode)
						.severity("STALE".equalsIgnoreCase(health.getStatus()) ? "HIGH" : "MEDIUM")
						.scopeType("SYSTEM")
						.resourceType("DATA_FEED")
						.resourceId(health.getCategory())
						.deduplicationKey(dedup)
						.title(String.format("External Data Feed Stale (%s)", health.getProviderName()))
						.description(String.format("%s data has not been updated within the expected threshold of %.0f hours (Current age: %.1f hours).",
								health.getProviderName(), health.getThresholdHours(), health.getActualAgeHours() != null ? health.getActualAgeHours() : 0.0))
						.details(createJsonDetails(
								"providerName", health.getProviderName(),
								"category", health.getCategory(),
								"status", health.getStatus(),
								"thresholdHours", health.getThresholdHours(),
								"actualAgeHours", health.getActualAgeHours(),
								"latestEffectiveDate", health.getLatestEffectiveDate(),
								"recordCount", health.getRecordCount(),
								"notes", health.getNotes()))
						.build());
			}
		}

		return findings;
	}

	/**
	 * Detailed health telemetry report for all external data providers.
	 */
	public List<ExternalDataHealthDTO> checkAllHealth() {
		List<ExternalDataHealthDTO> list = new ArrayList<>();
		list.add(checkFxMarketFeedHealth());
		list.add(checkCommodityPriceFeedHealth());
		return list;
	}

	private ExternalDataHealthDTO checkFxMarketFeedHealth() {
		LocalDateTime now = LocalDateTime.now();
		LocalDateTime lastExecution = null;
		Long recordCount = 0L;
		String latestDate = null;

		// 1. Check latest market_feed execution log
		LambdaQueryWrapper<ExecutionLog> wrapper = new LambdaQueryWrapper<>();
		wrapper.eq(ExecutionLog::getExecutionType, "market_feed")
				.orderByDesc(ExecutionLog::getExecutedAt)
				.last("LIMIT 1");
		ExecutionLog lastLog = executionLogMapper.selectOne(wrapper);
		if (lastLog != null && lastLog.getExecutedAt() != null) {
			lastExecution = lastLog.getExecutedAt();
		}

		// 2. Query market_exchange_rates table if available
		if (jdbcTemplate != null) {
			try {
				recordCount = jdbcTemplate.queryForObject(
						"SELECT COUNT(*) FROM market_exchange_rates", Long.class);
				Date maxDate = jdbcTemplate.queryForObject(
						"SELECT MAX(effective_date) FROM market_exchange_rates", Date.class);
				if (maxDate != null) {
					latestDate = maxDate.toLocalDate().toString();
				}
				Timestamp maxUpdated = jdbcTemplate.queryForObject(
						"SELECT MAX(updated_at) FROM market_exchange_rates", Timestamp.class);
				if (maxUpdated != null && lastExecution == null) {
					lastExecution = maxUpdated.toLocalDateTime();
				}
			} catch (Exception e) {
				log.debug("market_exchange_rates table query note: {}", e.getMessage());
			}
		}

		double ageHours = 0.0;
		if (lastExecution != null) {
			ageHours = Duration.between(lastExecution, now).toMinutes() / 60.0;
		} else {
			ageHours = 999.0;
		}

		String status = "FRESH";
		String notes = "Exchange rates actively updating.";
		if (lastExecution == null && (recordCount == null || recordCount == 0)) {
			status = "EMPTY";
			notes = "No market exchange rates or execution history recorded yet.";
		} else if (ageHours > FX_FRESHNESS_THRESHOLD_HOURS) {
			status = "STALE";
			notes = String.format("Feed execution delayed by %.1f hours past 24h threshold.", ageHours - FX_FRESHNESS_THRESHOLD_HOURS);
		} else if (ageHours > 12.0) {
			status = "WARNING";
			notes = "Execution approaching 24h freshness window.";
		}

		return ExternalDataHealthDTO.builder()
				.providerName("Peggy Live FX Engine (Open Exchange / Fallback)")
				.category("FX_RATES")
				.status(status)
				.lastSuccessfulIngestion(lastExecution)
				.latestEffectiveDate(latestDate != null ? latestDate : LocalDate.now().toString())
				.thresholdHours(FX_FRESHNESS_THRESHOLD_HOURS)
				.actualAgeHours(Math.round(ageHours * 10.0) / 10.0)
				.recordCount(recordCount != null ? recordCount : 0L)
				.notes(notes)
				.build();
	}

	private ExternalDataHealthDTO checkCommodityPriceFeedHealth() {
		LocalDateTime now = LocalDateTime.now();
		LocalDateTime lastExecution = null;
		Long recordCount = 0L;
		String latestDate = null;

		if (jdbcTemplate != null) {
			try {
				recordCount = jdbcTemplate.queryForObject(
						"SELECT COUNT(*) FROM commodity_price_snapshots", Long.class);
				Date maxDate = jdbcTemplate.queryForObject(
						"SELECT MAX(effective_date) FROM commodity_price_snapshots", Date.class);
				if (maxDate != null) {
					latestDate = maxDate.toLocalDate().toString();
				}
				Timestamp maxCreated = jdbcTemplate.queryForObject(
						"SELECT MAX(created_at) FROM commodity_price_snapshots", Timestamp.class);
				if (maxCreated != null) {
					lastExecution = maxCreated.toLocalDateTime();
				}
			} catch (Exception e) {
				log.debug("commodity_price_snapshots table query note: {}", e.getMessage());
			}
		}

		double ageHours = 0.0;
		if (lastExecution != null) {
			ageHours = Duration.between(lastExecution, now).toMinutes() / 60.0;
		} else {
			ageHours = 999.0;
		}

		String status = "FRESH";
		String notes = "Commodity item prices updated.";
		if (lastExecution == null && (recordCount == null || recordCount == 0)) {
			status = "EMPTY";
			notes = "No commodity price snapshots currently populated in database.";
		} else if (ageHours > COMMODITY_FRESHNESS_THRESHOLD_HOURS) {
			status = "STALE";
			notes = String.format("Commodity pricing delayed by %.1f hours past 48h threshold.", ageHours - COMMODITY_FRESHNESS_THRESHOLD_HOURS);
		} else if (ageHours > 24.0) {
			status = "WARNING";
			notes = "Price data older than 24 hours.";
		}

		return ExternalDataHealthDTO.builder()
				.providerName("Regional Commodity Price Scrapers (SP2KP / Pertamina / EIA)")
				.category("COMMODITY_PRICES")
				.status(status)
				.lastSuccessfulIngestion(lastExecution)
				.latestEffectiveDate(latestDate != null ? latestDate : LocalDate.now().toString())
				.thresholdHours(COMMODITY_FRESHNESS_THRESHOLD_HOURS)
				.actualAgeHours(Math.round(ageHours * 10.0) / 10.0)
				.recordCount(recordCount != null ? recordCount : 0L)
				.notes(notes)
				.build();
	}

	private String createJsonDetails(Object... keyValues) {
		try {
			Map<String, Object> map = new LinkedHashMap<>();
			for (int i = 0; i < keyValues.length; i += 2) {
				if (i + 1 < keyValues.length) {
					map.put(String.valueOf(keyValues[i]), keyValues[i + 1]);
				}
			}
			return objectMapper.writeValueAsString(map);
		} catch (Exception e) {
			return "{}";
		}
	}
}
