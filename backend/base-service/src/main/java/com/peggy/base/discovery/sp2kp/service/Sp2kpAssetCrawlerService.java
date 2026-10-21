package com.peggy.base.discovery.sp2kp.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.entity.ApiDiscoveryAsset;
import com.peggy.base.discovery.sp2kp.mapper.ApiDiscoveryAssetMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import org.jsoup.select.Elements;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Service for crawling public SP2KP frontend HTML and retrieving referenced JavaScript assets.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class Sp2kpAssetCrawlerService {

	private final Sp2kpDiscoveryProperties properties;
	private final ApiDiscoveryAssetMapper assetMapper;

	// Pattern to find script paths inside modulepreload links or inline import scripts
	private static final Pattern SCRIPT_PATH_PATTERN = Pattern.compile("[\"']([^\"']+\\.js(?:\\?[^\"']*)?)[\"']");

	/**
	 * Result containing the asset metadata and content (if newly fetched/changed).
	 */
	public record FetchedAsset(ApiDiscoveryAsset asset, String content, boolean changed) {}

	/**
	 * Crawl frontend HTML and fetch all referenced JavaScript assets.
	 */
	public List<FetchedAsset> crawlAssets(String baseUrlOverride) {
		String baseUrl = (baseUrlOverride != null && !baseUrlOverride.isBlank())
				? baseUrlOverride
				: properties.getBaseUrl();

		log.info("Starting SP2KP frontend asset crawl from base URL: {}", baseUrl);
		List<FetchedAsset> fetchedAssets = new ArrayList<>();

		try {
			// 1. Fetch main frontend HTML
			HttpClient httpClient = createHttpClient();
			HttpRequest htmlRequest = HttpRequest.newBuilder()
					.uri(URI.create(baseUrl))
					.header("User-Agent", properties.getUserAgent())
					.header("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8")
					.timeout(Duration.ofMillis(properties.getReadTimeoutMs()))
					.GET()
					.build();

			HttpResponse<String> htmlResponse = httpClient.send(htmlRequest, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
			int htmlStatus = htmlResponse.statusCode();

			if (htmlStatus != 200) {
				log.warn("Failed to fetch SP2KP frontend HTML: status {}", htmlStatus);
				return fetchedAssets;
			}

			String htmlBody = htmlResponse.body();
			log.info("Successfully fetched SP2KP frontend HTML ({} bytes)", htmlBody.length());

			// 2. Discover script URLs
			Set<String> scriptUrls = extractScriptUrls(baseUrl, htmlBody);
			log.info("Found {} candidate script URLs in SP2KP HTML", scriptUrls.size());

			// 3. Retrieve each script asset with rate-limiting and hash checking
			for (String scriptUrl : scriptUrls) {
				// Avoid crawling external unrelated domains (e.g. google-analytics, cloudflare cdn)
				if (!isAllowedAssetUrl(baseUrl, scriptUrl)) {
					log.debug("Skipping third-party external script URL: {}", scriptUrl);
					continue;
				}

				if (properties.getRequestDelayMs() > 0) {
					try {
						Thread.sleep(properties.getRequestDelayMs());
					} catch (InterruptedException ignored) {
						Thread.currentThread().interrupt();
						break;
					}
				}

				FetchedAsset fetched = fetchScriptAsset(httpClient, scriptUrl);
				if (fetched != null) {
					fetchedAssets.add(fetched);
				}
			}

		} catch (Exception e) {
			log.error("Error during SP2KP frontend asset crawl: {}", e.getMessage(), e);
		}

		return fetchedAssets;
	}

	/**
	 * Extracts referenced JavaScript asset URLs from HTML.
	 */
	public Set<String> extractScriptUrls(String baseUrl, String html) {
		Set<String> urls = new LinkedHashSet<>();
		try {
			Document doc = Jsoup.parse(html, baseUrl);

			// Extract from <script src="...">
			Elements scripts = doc.select("script[src]");
			for (Element script : scripts) {
				String absUrl = script.attr("abs:src");
				if (absUrl != null && !absUrl.isBlank()) {
					urls.add(absUrl);
				}
			}

			// Extract from <link rel="modulepreload" href="..."> or <link rel="preload" as="script" href="...">
			Elements links = doc.select("link[rel*=preload][href$=.js], link[rel=modulepreload][href]");
			for (Element link : links) {
				String absUrl = link.attr("abs:href");
				if (absUrl != null && !absUrl.isBlank()) {
					urls.add(absUrl);
				}
			}

			// Extract from inline scripts (e.g., Nuxt/Vite manifest imports)
			Elements inlineScripts = doc.select("script:not([src])");
			for (Element inline : inlineScripts) {
				String inlineText = inline.html();
				Matcher matcher = SCRIPT_PATH_PATTERN.matcher(inlineText);
				while (matcher.find()) {
					String candidatePath = matcher.group(1);
					if (candidatePath.endsWith(".js") || candidatePath.contains(".js?")) {
						String resolved = resolveUrl(baseUrl, candidatePath);
						if (resolved != null) {
							urls.add(resolved);
						}
					}
				}
			}

		} catch (Exception e) {
			log.warn("Jsoup parsing encountered an error, falling back to regex: {}", e.getMessage());
			urls.addAll(extractScriptUrlsRegex(baseUrl, html));
		}
		return urls;
	}

	/**
	 * Fallback regex extractor for script tags in case of HTML parsing issue.
	 */
	public Set<String> extractScriptUrlsRegex(String baseUrl, String html) {
		Set<String> urls = new LinkedHashSet<>();
		Pattern scriptSrcPattern = Pattern.compile("<script[^>]+src=[\"']([^\"']+)[\"']", Pattern.CASE_INSENSITIVE);
		Matcher matcher = scriptSrcPattern.matcher(html);
		while (matcher.find()) {
			String src = matcher.group(1);
			String resolved = resolveUrl(baseUrl, src);
			if (resolved != null) {
				urls.add(resolved);
			}
		}
		return urls;
	}

	/**
	 * Resolves relative or absolute asset URL against the base URL.
	 */
	public String resolveUrl(String baseUrl, String candidateUrl) {
		if (candidateUrl == null || candidateUrl.isBlank()) {
			return null;
		}
		try {
			URI baseUri = URI.create(baseUrl);
			URI resolved = baseUri.resolve(candidateUrl);
			return resolved.toString();
		} catch (Exception e) {
			log.debug("Unable to resolve candidate URL '{}' against base '{}': {}", candidateUrl, baseUrl, e.getMessage());
			return null;
		}
	}

	/**
	 * Checks whether asset URL belongs to SP2KP domain or configured base.
	 */
	public boolean isAllowedAssetUrl(String baseUrl, String assetUrl) {
		try {
			URI baseUri = URI.create(baseUrl);
			URI assetUri = URI.create(assetUrl);
			String baseHost = baseUri.getHost();
			String assetHost = assetUri.getHost();
			if (baseHost == null || assetHost == null) {
				return false;
			}
			return assetHost.equalsIgnoreCase(baseHost) || assetHost.endsWith("." + baseHost)
					|| assetHost.contains("kemendag.go.id");
		} catch (Exception e) {
			return false;
		}
	}

	/**
	 * Fetches a single script asset, checks hash against database, and saves/updates asset record.
	 */
	public FetchedAsset fetchScriptAsset(HttpClient httpClient, String scriptUrl) {
		ApiDiscoveryAsset asset = assetMapper.selectOne(
				new LambdaQueryWrapper<ApiDiscoveryAsset>().eq(ApiDiscoveryAsset::getAssetUrl, scriptUrl)
		);

		boolean isNew = (asset == null);
		if (isNew) {
			asset = ApiDiscoveryAsset.builder()
					.assetUrl(scriptUrl)
					.scanStatus("PENDING")
					.build();
		}

		try {
			HttpRequest request = HttpRequest.newBuilder()
					.uri(URI.create(scriptUrl))
					.header("User-Agent", properties.getUserAgent())
					.header("Accept", "*/*")
					.timeout(Duration.ofMillis(properties.getReadTimeoutMs()))
					.GET()
					.build();

			HttpResponse<byte[]> response = httpClient.send(request, HttpResponse.BodyHandlers.ofByteArray());
			int status = response.statusCode();
			byte[] bodyBytes = response.body();

			asset.setHttpStatus(status);
			asset.setLastFetchedAt(LocalDateTime.now());
			asset.setFileSizeBytes((long) (bodyBytes != null ? bodyBytes.length : 0));

			if (status != 200 || bodyBytes == null || bodyBytes.length == 0) {
				asset.setScanStatus("FAILED");
				asset.setErrorMessage("HTTP status: " + status);
				saveOrUpdateAsset(asset, isNew);
				return new FetchedAsset(asset, null, false);
			}

			// Check size limit
			if (bodyBytes.length > properties.getMaxResponseSizeBytes()) {
				asset.setScanStatus("FAILED");
				asset.setErrorMessage("Asset size " + bodyBytes.length + " exceeds maximum limit " + properties.getMaxResponseSizeBytes());
				saveOrUpdateAsset(asset, isNew);
				return new FetchedAsset(asset, null, false);
			}

			String contentHash = calculateSha256(bodyBytes);
			boolean contentChanged = !contentHash.equals(asset.getContentHash());

			asset.setContentHash(contentHash);
			asset.setScanStatus(contentChanged ? "SCANNED" : "UNCHANGED");
			asset.setErrorMessage(null);
			saveOrUpdateAsset(asset, isNew);

			String content = new String(bodyBytes, StandardCharsets.UTF_8);
			return new FetchedAsset(asset, content, contentChanged);

		} catch (Exception e) {
			log.error("Failed to fetch asset from {}: {}", scriptUrl, e.getMessage());
			asset.setScanStatus("FAILED");
			asset.setErrorMessage(e.getMessage());
			asset.setLastFetchedAt(LocalDateTime.now());
			saveOrUpdateAsset(asset, isNew);
			return new FetchedAsset(asset, null, false);
		}
	}

	private void saveOrUpdateAsset(ApiDiscoveryAsset asset, boolean isNew) {
		if (isNew) {
			assetMapper.insert(asset);
		} else {
			assetMapper.updateById(asset);
		}
	}

	public static String calculateSha256(byte[] data) {
		try {
			MessageDigest digest = MessageDigest.getInstance("SHA-256");
			byte[] hash = digest.digest(data);
			StringBuilder hexString = new StringBuilder();
			for (byte b : hash) {
				String hex = Integer.toHexString(0xff & b);
				if (hex.length() == 1) hexString.append('0');
				hexString.append(hex);
			}
			return hexString.toString();
		} catch (NoSuchAlgorithmException e) {
			throw new RuntimeException("SHA-256 algorithm not available", e);
		}
	}

	public HttpClient createHttpClient() {
		return HttpClient.newBuilder()
				.connectTimeout(Duration.ofMillis(properties.getConnectTimeoutMs()))
				.followRedirects(HttpClient.Redirect.NORMAL)
				.build();
	}
}
