package com.peggy.base.discovery.sp2kp.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.dto.HarImportResultDTO;
import com.peggy.base.discovery.sp2kp.enums.ConfidenceLevel;
import com.peggy.base.discovery.sp2kp.enums.DiscoverySource;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.io.InputStream;
import java.net.URI;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Service to parse and import browser DevTools HAR exports into candidate observations.
 * Redacts sensitive credentials, cookies, and tokens.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class Sp2kpHarImportService {

	private final Sp2kpDiscoveryProperties properties;
	private final ObjectMapper objectMapper;

	private static final Set<String> SENSITIVE_HEADERS = Set.of(
			"authorization", "cookie", "set-cookie", "proxy-authorization",
			"x-auth-token", "x-api-key", "token", "session", "api-key"
	);

	private static final Pattern MULTIPART_FIELD_PATTERN = Pattern.compile("name=[\"']([^\"']+)[\"']");

	/**
	 * Parses an uploaded HAR file, filters matching SP2KP API requests, and extracts candidate endpoints.
	 */
	public List<DiscoveredCandidate> parseHarStream(InputStream inputStream, String fileName, HarImportResultDTO summary) {
		List<DiscoveredCandidate> candidates = new ArrayList<>();
		try {
			JsonNode root = objectMapper.readTree(inputStream);
			JsonNode logNode = root.get("log");
			if (logNode == null || !logNode.has("entries")) {
				summary.getWarnings().add("Invalid HAR file format: missing 'log.entries' array.");
				return candidates;
			}

			JsonNode entries = logNode.get("entries");
			summary.setTotalEntriesInFile(entries.size());
			summary.setFileName(fileName);

			for (JsonNode entry : entries) {
				JsonNode requestNode = entry.get("request");
				if (requestNode == null) continue;

				String url = requestNode.path("url").asText("");
				if (url.isBlank()) continue;

				// Validate host and path scope
				URI uri;
				try {
					uri = URI.create(url);
				} catch (Exception e) {
					continue;
				}

				String host = uri.getHost();
				String path = uri.getPath();

				if (!isTargetHostAndPath(host, path)) {
					continue;
				}

				summary.setMatchingRequestsFound(summary.getMatchingRequestsFound() + 1);

				String method = requestNode.path("method").asText("GET").toUpperCase();
				String normalizedPath = Sp2kpJsExtractorService.normalizePath(path);

				// Extract query params
				List<String> queryParams = new ArrayList<>();
				JsonNode queryNode = requestNode.path("queryString");
				if (queryNode.isArray()) {
					for (JsonNode q : queryNode) {
						String qName = q.path("name").asText();
						if (!qName.isBlank() && !queryParams.contains(qName)) {
							queryParams.add(qName);
						}
					}
				}

				// Extract request content-type and form fields
				String requestContentType = null;
				List<String> formFields = new ArrayList<>();
				JsonNode headersNode = requestNode.path("headers");
				if (headersNode.isArray()) {
					for (JsonNode h : headersNode) {
						String hName = h.path("name").asText().toLowerCase();
						if ("content-type".equals(hName)) {
							requestContentType = h.path("value").asText();
						}
					}
				}

				JsonNode postDataNode = requestNode.get("postData");
				if (postDataNode != null) {
					if (requestContentType == null || requestContentType.isBlank()) {
						requestContentType = postDataNode.path("mimeType").asText(null);
					}

					// Extract params
					JsonNode paramsNode = postDataNode.path("params");
					if (paramsNode.isArray()) {
						for (JsonNode p : paramsNode) {
							String pName = p.path("name").asText();
							if (!pName.isBlank() && !formFields.contains(pName)) {
								formFields.add(pName);
							}
						}
					}

					// If multipart body text is present but params empty, parse boundary names
					String bodyText = postDataNode.path("text").asText("");
					if (formFields.isEmpty() && !bodyText.isBlank()) {
						Matcher fieldMatcher = MULTIPART_FIELD_PATTERN.matcher(bodyText);
						while (fieldMatcher.find()) {
							String fName = fieldMatcher.group(1);
							if (!fName.isBlank() && !formFields.contains(fName)) {
								formFields.add(fName);
							}
						}
					}
				}

				// Extract response metadata
				JsonNode responseNode = entry.get("response");
				Integer responseStatus = null;
				String responseContentType = null;
				String schemaSummary = null;
				Long responseSizeBytes = null;

				if (responseNode != null) {
					responseStatus = responseNode.path("status").asInt();
					JsonNode responseContent = responseNode.get("content");
					if (responseContent != null) {
						responseContentType = responseContent.path("mimeType").asText(null);
						responseSizeBytes = responseContent.path("size").asLong(0);
						String respText = responseContent.path("text").asText(null);
						schemaSummary = summarizeResponseBody(respText, responseContentType);
					}
				}

				DiscoveredCandidate candidate = DiscoveredCandidate.builder()
						.host(host)
						.path(normalizedPath)
						.httpMethod(method)
						.sourceUrl("har://" + fileName)
						.codeSnippet("Observed in HAR import: " + method + " " + normalizedPath)
						.discoverySource(DiscoverySource.HAR_IMPORT)
						.confidence(ConfidenceLevel.HIGH)
						.requestContentType(requestContentType)
						.requestFields(formFields)
						.queryParameters(queryParams)
						.httpStatus(responseStatus)
						.responseContentType(responseContentType)
						.responseBodySummary(schemaSummary)
						.responseSizeBytes(responseSizeBytes)
						.evidenceSummary("Browser DevTools observed request in " + fileName)
						.build();

				candidates.add(candidate);
				if (!summary.getImportedEndpoints().contains(method + " " + normalizedPath)) {
					summary.getImportedEndpoints().add(method + " " + normalizedPath);
				}
			}

		} catch (Exception e) {
			log.error("Failed to parse HAR input: {}", e.getMessage(), e);
			summary.getWarnings().add("Error parsing HAR file: " + e.getMessage());
		}

		return candidates;
	}

	/**
	 * Checks if host and path match SP2KP API target.
	 */
	public boolean isTargetHostAndPath(String host, String path) {
		if (host == null || path == null) return false;
		boolean hostMatches = host.equalsIgnoreCase(properties.getApiHost())
				|| host.contains("sp2kp.kemendag.go.id");
		boolean pathMatches = path.startsWith(properties.getApiPrefix());
		return hostMatches && pathMatches;
	}

	/**
	 * Safely creates a structural schema summary of the response body without storing sensitive rows.
	 */
	public String summarizeResponseBody(String bodyText, String mimeType) {
		if (bodyText == null || bodyText.isBlank()) {
			return null;
		}

		if (mimeType != null && mimeType.contains("json")) {
			try {
				JsonNode json = objectMapper.readTree(bodyText);
				return extractJsonStructure(json);
			} catch (Exception ignored) {
				// Fall back to truncated text
			}
		}

		// Truncate safe excerpt
		String sanitized = bodyText.replaceAll("(?i)(password|token|secret)[\"']?\\s*:\\s*[\"'][^\"']+[\"']", "$1:\"[REDACTED]\"");
		return sanitized.length() > 500 ? sanitized.substring(0, 500) + "..." : sanitized;
	}

	/**
	 * Generates a clean schema descriptor of JSON shapes: e.g. { "data": [ { "id": "number", "name": "string" } ] }
	 */
	public String extractJsonStructure(JsonNode node) {
		if (node == null || node.isNull()) return "null";
		if (node.isBoolean()) return "boolean";
		if (node.isNumber()) return "number";
		if (node.isTextual()) return "string";

		if (node.isArray()) {
			if (node.isEmpty()) return "[]";
			return "[" + extractJsonStructure(node.get(0)) + "]";
		}

		if (node.isObject()) {
			StringBuilder sb = new StringBuilder("{");
			Iterator<Map.Entry<String, JsonNode>> fields = node.fields();
			int count = 0;
			while (fields.hasNext() && count < 15) {
				Map.Entry<String, JsonNode> field = fields.next();
				if (count > 0) sb.append(", ");
				sb.append("\"").append(field.getKey()).append("\": ").append(extractJsonStructure(field.getValue()));
				count++;
			}
			if (fields.hasNext()) {
				sb.append(", ...");
			}
			sb.append("}");
			return sb.toString();
		}

		return "unknown";
	}

	/**
	 * Redacts sensitive header names and values.
	 */
	public static boolean isSensitiveHeader(String headerName) {
		return headerName != null && SENSITIVE_HEADERS.contains(headerName.toLowerCase().trim());
	}
}
