package com.peggy.base.discovery.sp2kp;

import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.enums.ConfidenceLevel;
import com.peggy.base.discovery.sp2kp.service.Sp2kpJsExtractorService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class Sp2kpJsExtractorServiceTest {

	private Sp2kpDiscoveryProperties properties;
	private Sp2kpJsExtractorService service;

	@BeforeEach
	void setUp() {
		properties = new Sp2kpDiscoveryProperties();
		service = new Sp2kpJsExtractorService(properties);
	}

	@Test
	@DisplayName("Should extract absolute and relative API endpoints with method inference")
	void testExtractCandidatesBasic() {
		String jsContent = """
				function fetchPriceComparison(data) {
					return axios.post("https://api-sp2kp.kemendag.go.id/report/api/average-price/generate-perbandingan-harga", data);
				}
				function getCommodityList() {
					return axios.get('/report/api/commodity/list');
				}
				const summaryUrl = '/report/api/market/summary';
				""";

		List<DiscoveredCandidate> candidates = service.extractCandidates("https://sp2kp.kemendag.go.id/app.js", jsContent);

		assertThat(candidates).hasSize(3);

		DiscoveredCandidate c1 = candidates.stream()
				.filter(c -> c.getPath().contains("generate-perbandingan-harga"))
				.findFirst().orElseThrow();
		assertThat(c1.getHttpMethod()).isEqualTo("POST");
		assertThat(c1.getConfidence()).isEqualTo(ConfidenceLevel.HIGH);
		assertThat(c1.getHost()).isEqualTo("api-sp2kp.kemendag.go.id");

		DiscoveredCandidate c2 = candidates.stream()
				.filter(c -> c.getPath().contains("commodity/list"))
				.findFirst().orElseThrow();
		assertThat(c2.getHttpMethod()).isEqualTo("GET");
		assertThat(c2.getConfidence()).isEqualTo(ConfidenceLevel.HIGH);

		DiscoveredCandidate c3 = candidates.stream()
				.filter(c -> c.getPath().contains("market/summary"))
				.findFirst().orElseThrow();
		assertThat(c3.getHttpMethod()).isEqualTo("UNKNOWN");
		assertThat(c3.getConfidence()).isEqualTo(ConfidenceLevel.MEDIUM);
	}

	@Test
	@DisplayName("Should handle minified JS and escaped unicode/slashes")
	void testMinifiedAndEscapedJs() {
		// Minified with escaped slashes (\/) and unicode (\u002F)
		String minifiedJs = "var a=e.get(\"\\/report\\/api\\/regional\\/provinces\"),b=t.post(\"\\u002Freport\\u002Fapi\\u002Fprice\\u002Ftrend\");";

		List<DiscoveredCandidate> candidates = service.extractCandidates("https://sp2kp.kemendag.go.id/min.js", minifiedJs);

		assertThat(candidates).hasSize(2);

		assertThat(candidates).extracting(DiscoveredCandidate::getPath)
				.containsExactlyInAnyOrder(
						"/report/api/regional/provinces",
						"/report/api/price/trend"
				);

		DiscoveredCandidate province = candidates.stream().filter(c -> c.getPath().contains("provinces")).findFirst().orElseThrow();
		assertThat(province.getHttpMethod()).isEqualTo("GET");

		DiscoveredCandidate trend = candidates.stream().filter(c -> c.getPath().contains("trend")).findFirst().orElseThrow();
		assertThat(trend.getHttpMethod()).isEqualTo("POST");
	}

	@Test
	@DisplayName("Should avoid treating arbitrary Indonesian words as endpoints without API context")
	void testAvoidFalsePositives() {
		String benignJs = """
				const title = "Informasi harga komoditas dan wilayah pasar";
				let harga = 50000;
				let komoditas = "Beras Medium";
				let wilayah = "DKI Jakarta";
				""";

		List<DiscoveredCandidate> candidates = service.extractCandidates("https://sp2kp.kemendag.go.id/text.js", benignJs);

		assertThat(candidates).isEmpty();
	}

	@Test
	@DisplayName("Should detect keyword match for generate-perbandingan-harga and default to POST")
	void testKnownKeywordMatch() {
		String js = "const endpointName = 'generate-perbandingan-harga';";
		List<DiscoveredCandidate> candidates = service.extractCandidates("https://sp2kp.kemendag.go.id/const.js", js);

		assertThat(candidates).hasSize(1);
		DiscoveredCandidate c = candidates.get(0);
		assertThat(c.getPath()).isEqualTo("/report/api/generate-perbandingan-harga");
		assertThat(c.getHttpMethod()).isEqualTo("POST");
	}
}
