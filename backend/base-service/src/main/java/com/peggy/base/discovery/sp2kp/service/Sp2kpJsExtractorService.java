package com.peggy.base.discovery.sp2kp.service;

import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.enums.ConfidenceLevel;
import com.peggy.base.discovery.sp2kp.enums.DiscoverySource;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Static analysis engine for extracting API endpoints from JavaScript bundles.
 * Supports minified JS, escaped characters, and HTTP method association.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class Sp2kpJsExtractorService {

	private final Sp2kpDiscoveryProperties properties;

	// Pattern 1: Absolute URLs pointing to report API: https?://api-sp2kp.kemendag.go.id/report/api/[a-zA-Z0-9_\-\/]+
	private static final Pattern ABSOLUTE_API_URL_PATTERN = Pattern.compile(
			"https?://(?:api-sp2kp\\.kemendag\\.go\\.id|sp2kp\\.kemendag\\.go\\.id)(/report/api/[a-zA-Z0-9_\\-/]+)",
			Pattern.CASE_INSENSITIVE
	);

	// Pattern 2: Relative paths starting with /report/api/
	private static final Pattern RELATIVE_API_PATH_PATTERN = Pattern.compile(
			"[\"'](/report/api/[a-zA-Z0-9_\\-/]+)[\"']",
			Pattern.CASE_INSENSITIVE
	);

	// Pattern 3: Template strings with /report/api/
	private static final Pattern TEMPLATE_API_PATTERN = Pattern.compile(
			"`(/report/api/[^`\"']+)`"
	);

	// Pattern 4: Method declarations with API path, e.g. { method: 'POST', url: '/report/api/...' } or axios.post('/report/api/...')
	private static final Pattern HTTP_METHOD_AROUND_PATH_PATTERN = Pattern.compile(
			"(?i)(?:(GET|POST|PUT|DELETE|PATCH)\\s*\\([\"'`]|method\\s*:\\s*[\"'](GET|POST|PUT|DELETE|PATCH)[\"']|[\"'](GET|POST|PUT|DELETE|PATCH)[\"']\\s*,\\s*[\"']?\\s*url)"
	);

	// Pattern 5: Specific known endpoint naming pattern: generate-perbandingan-harga or average-price
	private static final Pattern KNOWN_ENDPOINT_KEYWORD_PATTERN = Pattern.compile(
			"[\"']([a-zA-Z0-9_\\-/]*generate-perbandingan-harga[a-zA-Z0-9_\\-/]*)[\"']",
			Pattern.CASE_INSENSITIVE
	);

	/**
	 * Scans JavaScript content and returns discovered candidates.
	 */
	public List<DiscoveredCandidate> extractCandidates(String scriptUrl, String jsContent) {
		if (jsContent == null || jsContent.isBlank()) {
			return Collections.emptyList();
		}

		// 1. Unescape JS string literals (\/ and \u002F)
		String normalizedJs = unescapeJs(jsContent);
		Map<String, DiscoveredCandidate> candidatesByKey = new LinkedHashMap<>();

		// Match absolute URLs
		Matcher absMatcher = ABSOLUTE_API_URL_PATTERN.matcher(normalizedJs);
		while (absMatcher.find()) {
			String path = normalizePath(absMatcher.group(1));
			if (isValidApiPath(path)) {
				int start = Math.max(0, absMatcher.start() - 100);
				int end = Math.min(normalizedJs.length(), absMatcher.end() + 100);
				String snippet = normalizedJs.substring(start, end);

				String prefix = normalizedJs.substring(Math.max(0, absMatcher.start() - 50), absMatcher.start());
				String suffix = normalizedJs.substring(absMatcher.end(), Math.min(normalizedJs.length(), absMatcher.end() + 60));
				String method = inferHttpMethod(prefix, suffix);
				ConfidenceLevel confidence = (method != null && !"UNKNOWN".equals(method)) ? ConfidenceLevel.HIGH : ConfidenceLevel.MEDIUM;

				addOrMergeCandidate(candidatesByKey, path, method, properties.getApiHost(), scriptUrl, snippet, confidence, "Absolute URL match");
			}
		}

		// Match relative paths
		Matcher relMatcher = RELATIVE_API_PATH_PATTERN.matcher(normalizedJs);
		while (relMatcher.find()) {
			String path = normalizePath(relMatcher.group(1));
			if (isValidApiPath(path)) {
				int start = Math.max(0, relMatcher.start() - 100);
				int end = Math.min(normalizedJs.length(), relMatcher.end() + 100);
				String snippet = normalizedJs.substring(start, end);

				String prefix = normalizedJs.substring(Math.max(0, relMatcher.start() - 50), relMatcher.start());
				String suffix = normalizedJs.substring(relMatcher.end(), Math.min(normalizedJs.length(), relMatcher.end() + 60));
				String method = inferHttpMethod(prefix, suffix);
				ConfidenceLevel confidence = (method != null && !"UNKNOWN".equals(method)) ? ConfidenceLevel.HIGH : ConfidenceLevel.MEDIUM;

				addOrMergeCandidate(candidatesByKey, path, method, properties.getApiHost(), scriptUrl, snippet, confidence, "Relative path match");
			}
		}

		// Match template strings
		Matcher tplMatcher = TEMPLATE_API_PATTERN.matcher(normalizedJs);
		while (tplMatcher.find()) {
			String raw = tplMatcher.group(1);
			String cleanedPath = raw.replaceAll("\\$\\{[^}]+}", "{param}");
			String path = normalizePath(cleanedPath);
			if (isValidApiPath(path)) {
				int start = Math.max(0, tplMatcher.start() - 100);
				int end = Math.min(normalizedJs.length(), tplMatcher.end() + 100);
				String snippet = normalizedJs.substring(start, end);

				String prefix = normalizedJs.substring(Math.max(0, tplMatcher.start() - 50), tplMatcher.start());
				String suffix = normalizedJs.substring(tplMatcher.end(), Math.min(normalizedJs.length(), tplMatcher.end() + 60));
				String method = inferHttpMethod(prefix, suffix);

				addOrMergeCandidate(candidatesByKey, path, method, properties.getApiHost(), scriptUrl, snippet, ConfidenceLevel.MEDIUM, "Template string match");
			}
		}

		// Match known endpoint keyword (e.g., generate-perbandingan-harga)
		Matcher keywordMatcher = KNOWN_ENDPOINT_KEYWORD_PATTERN.matcher(normalizedJs);
		while (keywordMatcher.find()) {
			String matchedStr = keywordMatcher.group(1);
			String candidatePath = matchedStr.startsWith("/") ? matchedStr : "/report/api/" + matchedStr;
			if (!candidatePath.startsWith("/report/api/")) {
				candidatePath = "/report/api/" + candidatePath.replaceAll("^/+", "");
			}
			String path = normalizePath(candidatePath);
			if (isValidApiPath(path)) {
				int start = Math.max(0, keywordMatcher.start() - 100);
				int end = Math.min(normalizedJs.length(), keywordMatcher.end() + 100);
				String snippet = normalizedJs.substring(start, end);

				String prefix = normalizedJs.substring(Math.max(0, keywordMatcher.start() - 50), keywordMatcher.start());
				String suffix = normalizedJs.substring(keywordMatcher.end(), Math.min(normalizedJs.length(), keywordMatcher.end() + 60));
				String method = inferHttpMethod(prefix, suffix);
				if (path.contains("generate-perbandingan-harga") && (method == null || "UNKNOWN".equals(method))) {
					// Known user observation indicates POST
					method = "POST";
				}
				ConfidenceLevel confidence = (method != null && !"UNKNOWN".equals(method)) ? ConfidenceLevel.HIGH : ConfidenceLevel.MEDIUM;

				addOrMergeCandidate(candidatesByKey, path, method, properties.getApiHost(), scriptUrl, snippet, confidence, "Known keyword pattern match");
			}
		}

		return new ArrayList<>(candidatesByKey.values());
	}

	/**
	 * Unescapes escaped slashes and unicode forward slashes commonly seen in minified JS bundles.
	 */
	public static String unescapeJs(String js) {
		if (js == null) return "";
		return js.replace("\\/", "/")
				.replace("\\u002F", "/")
				.replace("\\u002f", "/");
	}

	/**
	 * Normalizes an API path by collapsing double slashes, removing trailing slashes, and trimming.
	 */
	public static String normalizePath(String path) {
		if (path == null) return "";
		String normalized = path.trim().replaceAll("//+", "/");
		if (normalized.endsWith("/") && normalized.length() > 1) {
			normalized = normalized.substring(0, normalized.length() - 1);
		}
		// Strip query string if any was attached
		int qIdx = normalized.indexOf('?');
		if (qIdx != -1) {
			normalized = normalized.substring(0, qIdx);
		}
		return normalized;
	}

	/**
	 * Validates whether the path is a legitimate SP2KP reporting API path.
	 * Filters out random word occurrences or invalid characters.
	 */
	public boolean isValidApiPath(String path) {
		if (path == null || path.isBlank()) return false;
		if (!path.startsWith(properties.getApiPrefix())) return false;
		if (path.length() <= properties.getApiPrefix().length()) return false;
		// Must not contain spaces, HTML tags, or script markers
		return !path.contains(" ") && !path.contains("<") && !path.contains(">") && !path.contains(";")
				&& path.matches("^/[a-zA-Z0-9_\\-/{}.]+$");
	}

	/**
	 * Infers HTTP method from the localized code immediately preceding or following the URL.
	 */
	public String inferHttpMethod(String prefix, String suffix) {
		if (prefix != null && !prefix.isBlank()) {
			String lowerPrefix = prefix.toLowerCase();
			if (lowerPrefix.contains("post(") || lowerPrefix.contains(".post") || lowerPrefix.contains("method:'post'") || lowerPrefix.contains("method:\"post\"")) {
				return "POST";
			}
			if (lowerPrefix.contains("get(") || lowerPrefix.contains(".get") || lowerPrefix.contains("method:'get'") || lowerPrefix.contains("method:\"get\"")) {
				return "GET";
			}
			if (lowerPrefix.contains("put(") || lowerPrefix.contains(".put") || lowerPrefix.contains("method:'put'") || lowerPrefix.contains("method:\"put\"")) {
				return "PUT";
			}
			if (lowerPrefix.contains("delete(") || lowerPrefix.contains(".delete") || lowerPrefix.contains("method:'delete'") || lowerPrefix.contains("method:\"delete\"")) {
				return "DELETE";
			}
		}

		if (suffix != null && !suffix.isBlank()) {
			String lowerSuffix = suffix.toLowerCase();
			Matcher matcher = Pattern.compile("(?i)method\\s*:\\s*[\"'](GET|POST|PUT|DELETE|PATCH)[\"']").matcher(lowerSuffix);
			if (matcher.find()) {
				return matcher.group(1).toUpperCase();
			}
		}

		return "UNKNOWN";
	}

	private void addOrMergeCandidate(Map<String, DiscoveredCandidate> map,
									String path,
									String method,
									String host,
									String sourceUrl,
									String snippet,
									ConfidenceLevel confidence,
									String evidence) {
		String finalMethod = (method != null && !method.isBlank()) ? method.toUpperCase() : "UNKNOWN";
		String key = host + "::" + path + "::" + finalMethod;

		DiscoveredCandidate existing = map.get(key);
		if (existing == null) {
			map.put(key, DiscoveredCandidate.builder()
					.host(host)
					.path(path)
					.httpMethod(finalMethod)
					.sourceUrl(sourceUrl)
					.codeSnippet(cleanSnippet(snippet))
					.discoverySource(DiscoverySource.FRONTEND_ASSET)
					.confidence(confidence)
					.evidenceSummary(evidence)
					.build());
		} else {
			// Upgrade confidence if new evidence is higher
			if (confidence == ConfidenceLevel.HIGH) {
				existing.setConfidence(ConfidenceLevel.HIGH);
			}
		}
	}

	private String cleanSnippet(String snippet) {
		if (snippet == null) return "";
		String trimmed = snippet.trim().replaceAll("\\s+", " ");
		return trimmed.length() > 250 ? trimmed.substring(0, 250) + "..." : trimmed;
	}
}
