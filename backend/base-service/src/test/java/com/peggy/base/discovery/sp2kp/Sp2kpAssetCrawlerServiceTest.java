package com.peggy.base.discovery.sp2kp;

import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.mapper.ApiDiscoveryAssetMapper;
import com.peggy.base.discovery.sp2kp.service.Sp2kpAssetCrawlerService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.nio.charset.StandardCharsets;
import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;

@ExtendWith(MockitoExtension.class)
class Sp2kpAssetCrawlerServiceTest {

	private Sp2kpDiscoveryProperties properties;

	@Mock
	private ApiDiscoveryAssetMapper assetMapper;

	private Sp2kpAssetCrawlerService service;

	@BeforeEach
	void setUp() {
		properties = new Sp2kpDiscoveryProperties();
		service = new Sp2kpAssetCrawlerService(properties, assetMapper);
	}

	@Test
	@DisplayName("Should extract script URLs from HTML including absolute, relative, and modulepreload links")
	void testExtractScriptUrls() {
		String html = """
				<!DOCTYPE html>
				<html>
				<head>
					<link rel="modulepreload" href="/_nuxt/entry.B0q8wXy.js">
					<link rel="preload" as="script" href="https://sp2kp.kemendag.go.id/assets/vendor.js">
					<script src="/_nuxt/app.12345.js?v=2"></script>
					<script src="https://sp2kp.kemendag.go.id/custom/report.js"></script>
					<script src="https://www.google-analytics.com/analytics.js"></script>
				</head>
				<body>
					<script>
						const dynamicImport = "/_nuxt/page-report.5678.js";
					</script>
				</body>
				</html>
				""";

		Set<String> urls = service.extractScriptUrls("https://sp2kp.kemendag.go.id", html);

		assertThat(urls).contains(
				"https://sp2kp.kemendag.go.id/_nuxt/entry.B0q8wXy.js",
				"https://sp2kp.kemendag.go.id/assets/vendor.js",
				"https://sp2kp.kemendag.go.id/_nuxt/app.12345.js?v=2",
				"https://sp2kp.kemendag.go.id/custom/report.js",
				"https://www.google-analytics.com/analytics.js",
				"https://sp2kp.kemendag.go.id/_nuxt/page-report.5678.js"
		);
	}

	@Test
	@DisplayName("Should correctly filter allowed domain assets and reject third-party trackers")
	void testIsAllowedAssetUrl() {
		String baseUrl = "https://sp2kp.kemendag.go.id";

		assertThat(service.isAllowedAssetUrl(baseUrl, "https://sp2kp.kemendag.go.id/_nuxt/entry.js")).isTrue();
		assertThat(service.isAllowedAssetUrl(baseUrl, "https://api-sp2kp.kemendag.go.id/static/bundle.js")).isTrue();
		assertThat(service.isAllowedAssetUrl(baseUrl, "https://cdn.kemendag.go.id/js/main.js")).isTrue();

		assertThat(service.isAllowedAssetUrl(baseUrl, "https://www.google-analytics.com/analytics.js")).isFalse();
		assertThat(service.isAllowedAssetUrl(baseUrl, "https://connect.facebook.net/en_US/sdk.js")).isFalse();
		assertThat(service.isAllowedAssetUrl(baseUrl, "https://malicious-site.com/hack.js")).isFalse();
	}

	@Test
	@DisplayName("Should correctly resolve relative and absolute URLs against base")
	void testResolveUrl() {
		String baseUrl = "https://sp2kp.kemendag.go.id/subpath/";

		assertThat(service.resolveUrl(baseUrl, "/root.js")).isEqualTo("https://sp2kp.kemendag.go.id/root.js");
		assertThat(service.resolveUrl(baseUrl, "relative.js")).isEqualTo("https://sp2kp.kemendag.go.id/subpath/relative.js");
		assertThat(service.resolveUrl(baseUrl, "https://sp2kp.kemendag.go.id/abs.js")).isEqualTo("https://sp2kp.kemendag.go.id/abs.js");
		assertThat(service.resolveUrl(baseUrl, null)).isNull();
	}

	@Test
	@DisplayName("Should calculate consistent SHA-256 content hashes")
	void testCalculateSha256() {
		byte[] content = "console.log('hello world');".getBytes(StandardCharsets.UTF_8);
		String hash1 = Sp2kpAssetCrawlerService.calculateSha256(content);
		String hash2 = Sp2kpAssetCrawlerService.calculateSha256(content);

		assertThat(hash1).isNotEmpty().hasSize(64);
		assertThat(hash1).isEqualTo(hash2);
	}
}
