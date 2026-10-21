package com.peggy.base.discovery.sp2kp.service;

import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.enums.ConfidenceLevel;
import com.peggy.base.discovery.sp2kp.enums.DiscoverySource;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.*;

/**
 * Controlled candidate generator based on structural patterns observed in frontend source code.
 * Strictly bounded: no brute-force, no arbitrary dictionary attacks, no automatic network requests.
 * Static generation is completely decoupled from active probing.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class Sp2kpCandidateGeneratorService {

	private final Sp2kpDiscoveryProperties properties;

	// Conservative, structured suffix variations based on typical Kemendag SP2KP reporting patterns
	private static final List<String> COMMON_REPORT_ACTION_SUFFIXES = List.of(
			"generate",
			"generate-perbandingan-harga",
			"get-average-price",
			"list",
			"summary",
			"export-excel",
			"export-pdf"
	);

	/**
	 * Generates a bounded list of candidate endpoints derived from already verified/observed base paths.
	 */
	public List<DiscoveredCandidate> generateCandidates(Collection<String> knownPaths) {
		if (!properties.isCandidateGenerationEnabled()) {
			log.info("Candidate generation is disabled by configuration (sp2kp.discovery.candidate-generation-enabled = false)");
			return Collections.emptyList();
		}

		List<DiscoveredCandidate> candidates = new ArrayList<>();
		Set<String> knownPrefixes = new LinkedHashSet<>();

		// 1. Extract known prefixes from observed paths (e.g., /report/api/average-price)
		for (String path : knownPaths) {
			if (path != null && path.startsWith(properties.getApiPrefix())) {
				String relative = path.substring(properties.getApiPrefix().length());
				int slashIdx = relative.indexOf('/');
				if (slashIdx != -1) {
					String section = relative.substring(0, slashIdx);
					knownPrefixes.add(properties.getApiPrefix() + section);
				}
			}
		}

		// Ensure primary reporting section is included
		knownPrefixes.add("/report/api/average-price");
		knownPrefixes.add("/report/api/commodity");

		// 2. Generate conservative structural variations (max 20 candidates total)
		int count = 0;
		for (String prefix : knownPrefixes) {
			for (String action : COMMON_REPORT_ACTION_SUFFIXES) {
				if (count >= 20) break;
				String candidatePath = prefix + "/" + action;
				if (!knownPaths.contains(candidatePath)) {
					candidates.add(DiscoveredCandidate.builder()
							.host(properties.getApiHost())
							.path(candidatePath)
							.httpMethod("UNKNOWN")
							.sourceUrl("generator://pattern-derivation")
							.codeSnippet("Derived candidate from structural prefix: " + prefix)
							.discoverySource(DiscoverySource.CANDIDATE_GENERATION)
							.confidence(ConfidenceLevel.LOW)
							.evidenceSummary("Derived from observed prefix " + prefix + " without network verification")
							.build());
					count++;
				}
			}
		}

		log.info("Generated {} bounded candidates based on {} observed prefixes", candidates.size(), knownPrefixes.size());
		return candidates;
	}
}
