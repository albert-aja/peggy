package com.peggy.base.masterdata;

import com.peggy.base.masterdata.util.MerchantNormalizationUtil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class MerchantNormalizationUtilTest {

	@Test
	@DisplayName("Normalization handles whitespace, punctuation, case, and Unicode")
	void testNormalize() {
		// Whitespace & case
		assertEquals("starbucks", MerchantNormalizationUtil.normalize("   Starbucks   "));
		assertEquals("starbucks coffee", MerchantNormalizationUtil.normalize("Starbucks    Coffee"));

		// Punctuation removal
		assertEquals("mcdonald s", MerchantNormalizationUtil.normalize("McDonald's"));
		assertEquals("pt bank central asia tbk", MerchantNormalizationUtil.normalize("PT. Bank Central Asia, Tbk."));
		assertEquals("tokopedia co id", MerchantNormalizationUtil.normalize("tokopedia.co.id"));

		// Unicode NFKC normalization
		// e.g. Fullwidth characters 'Ｓｔａｒｂｕｃｋｓ' -> 'starbucks'
		assertEquals("starbucks", MerchantNormalizationUtil.normalize("\uFF33\uFF54\uFF41\uFF52\uFF42\uFF55\uFF43\uFF4B\uFF53"));

		// Null & empty
		assertEquals("", MerchantNormalizationUtil.normalize(null));
		assertEquals("", MerchantNormalizationUtil.normalize("   "));
	}

	@Test
	@DisplayName("Similarity score: exact match returns 1.0, similar returns high score, distinct returns low score")
	void testCalculateSimilarity() {
		assertEquals(1.0, MerchantNormalizationUtil.calculateSimilarity("starbucks", "starbucks"));
		assertEquals(0.0, MerchantNormalizationUtil.calculateSimilarity("starbucks", ""));

		// Close variations
		double sim1 = MerchantNormalizationUtil.calculateSimilarity("starbucks", "starbuck");
		assertTrue(sim1 > 0.85, "Similarity between 'starbucks' and 'starbuck' should be > 0.85, got " + sim1);

		double sim2 = MerchantNormalizationUtil.calculateSimilarity("starbucks coffee", "starbucks cafe");
		assertTrue(sim2 > 0.70, "Similarity should be > 0.70, got " + sim2);

		// Completely distinct businesses
		double sim3 = MerchantNormalizationUtil.calculateSimilarity("starbucks", "indomaret");
		assertTrue(sim3 < 0.35, "Similarity between completely distinct names should be low, got " + sim3);
	}
}
