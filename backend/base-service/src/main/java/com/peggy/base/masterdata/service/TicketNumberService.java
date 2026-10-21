package com.peggy.base.masterdata.service;

import com.peggy.base.masterdata.mapper.MasterDataRequestMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.concurrent.atomic.AtomicLong;

/**
 * Service responsible for concurrency-safe ticket number generation.
 * Format: {COUNTRY_OR_SCOPE}-{CATEGORY}-{RUNNING_NUMBER}
 * e.g. ID-INS-00001, ID-MRC-00002, GLB-MRC-00003
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class TicketNumberService {

	private final MasterDataRequestMapper masterDataRequestMapper;
	private final AtomicLong fallbackSeq = new AtomicLong(1);

	/**
	 * Generates a unique, concurrency-safe ticket code.
	 *
	 * @param countryCode e.g. "ID", or null/blank if global
	 * @param scope       "LOCAL" or "GLB"
	 * @param category    "INS" or "MRC"
	 * @return formatted ticket code, e.g. "ID-INS-00001"
	 */
	public String generateTicketCode(String countryCode, String scope, String category) {
		String prefix;
		if ("GLB".equalsIgnoreCase(scope) || (countryCode == null || countryCode.isBlank())) {
			prefix = "GLB";
		} else {
			prefix = countryCode.trim().toUpperCase();
		}

		String cleanCategory = (category != null ? category.trim().toUpperCase() : "REQ");

		long seqValue;
		try {
			Long seq = masterDataRequestMapper.getNextTicketSeq();
			seqValue = (seq != null) ? seq : fallbackSeq.getAndIncrement();
		} catch (Exception e) {
			log.warn("Could not retrieve nextval('request_ticket_seq') from database, using atomic fallback: {}", e.getMessage());
			seqValue = fallbackSeq.getAndIncrement();
		}

		// Minimum 5-digit zero-padding, expands naturally if > 99999
		String formattedNumber = (seqValue < 100000) ? String.format("%05d", seqValue) : String.valueOf(seqValue);

		return String.format("%s-%s-%s", prefix, cleanCategory, formattedNumber);
	}
}
