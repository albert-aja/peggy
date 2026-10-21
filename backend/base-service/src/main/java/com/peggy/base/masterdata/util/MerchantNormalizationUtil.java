package com.peggy.base.masterdata.util;

import java.text.Normalizer;
import java.util.Locale;

/**
 * Normalization and fuzzy matching utility for merchant and institution names.
 */
public final class MerchantNormalizationUtil {

	private MerchantNormalizationUtil() {}

	/**
	 * Normalizes a merchant or institution name according to domain rules:
	 * 1. Unicode NFKC normalization
	 * 2. Trim whitespace
	 * 3. Lowercase (Locale.ROOT)
	 * 4. Punctuation removal (keep alphanumeric and single spaces)
	 * 5. Collapse repeated whitespaces into a single space
	 */
	public static String normalize(String name) {
		if (name == null) {
			return "";
		}

		// 1. Unicode NFKC normalization
		String normalized = Normalizer.normalize(name, Normalizer.Form.NFKC);

		// 2. Lowercase
		normalized = normalized.toLowerCase(Locale.ROOT);

		// 3. Replace punctuation and symbols with a space to separate words
		normalized = normalized.replaceAll("[^\\p{Alnum}\\s]", " ");

		// 4. Collapse repeated whitespace and trim
		normalized = normalized.replaceAll("\\s+", " ").trim();

		return normalized;
	}

	/**
	 * Calculates Levenshtein-based similarity between two normalized strings.
	 * Returns a score between 0.0 (no match) and 1.0 (exact match).
	 */
	public static double calculateSimilarity(String s1, String s2) {
		if (s1 == null || s2 == null) {
			return 0.0;
		}
		if (s1.equals(s2)) {
			return 1.0;
		}
		if (s1.isEmpty() || s2.isEmpty()) {
			return 0.0;
		}

		int distance = levenshteinDistance(s1, s2);
		int maxLength = Math.max(s1.length(), s2.length());
		return 1.0 - ((double) distance / maxLength);
	}

	private static int levenshteinDistance(String a, String b) {
		int[] costs = new int[b.length() + 1];
		for (int j = 0; j <= b.length(); j++) {
			costs[j] = j;
		}

		for (int i = 1; i <= a.length(); i++) {
			costs[0] = i;
			int nw = i - 1;
			for (int j = 1; j <= b.length(); j++) {
				int cj = Math.min(
						1 + Math.min(costs[j], costs[j - 1]),
						a.charAt(i - 1) == b.charAt(j - 1) ? nw : nw + 1
				);
				nw = costs[j];
				costs[j] = cj;
			}
		}
		return costs[b.length()];
	}
}
