package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.masterdata.dto.MerchantDuplicateCandidateDTO;
import com.peggy.base.masterdata.entity.Merchant;
import com.peggy.base.masterdata.entity.MerchantAlias;
import com.peggy.base.masterdata.mapper.MerchantAliasMapper;
import com.peggy.base.masterdata.mapper.MerchantMapper;
import com.peggy.base.masterdata.util.MerchantNormalizationUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.*;

/**
 * Service for detecting merchant duplicates and suggesting plausible matches.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class MerchantDuplicateService {

	private static final double FUZZY_THRESHOLD = 0.65;

	private final MerchantMapper merchantMapper;
	private final MerchantAliasMapper merchantAliasMapper;

	/**
	 * Finds possible merchant duplicates based on normalization, alias, and fuzzy matching.
	 *
	 * @param rawName     raw requested merchant name
	 * @param countryId   country ID (nullable for global)
	 * @param scope       'LOCAL' or 'GLB'
	 * @return list of duplicate candidates sorted by similarity score descending
	 */
	public List<MerchantDuplicateCandidateDTO> findDuplicates(String rawName, Long countryId, String scope) {
		String normalized = MerchantNormalizationUtil.normalize(rawName);
		if (normalized.isEmpty()) {
			return Collections.emptyList();
		}

		Map<Long, MerchantDuplicateCandidateDTO> candidateMap = new LinkedHashMap<>();

		// Fetch active merchants (optionally scoped by country/global)
		LambdaQueryWrapper<Merchant> query = new LambdaQueryWrapper<>();
		query.eq(Merchant::getDeleted, 0);
		if ("LOCAL".equalsIgnoreCase(scope) && countryId != null) {
			query.and(q -> q.eq(Merchant::getCountryId, countryId).or().isNull(Merchant::getCountryId));
		}
		List<Merchant> merchants = merchantMapper.selectList(query);

		// 1. Priority 1: Exact normalized-name match
		for (Merchant m : merchants) {
			String mNorm = (m.getNormalizedName() != null) ? m.getNormalizedName() : MerchantNormalizationUtil.normalize(m.getName());
			if (normalized.equalsIgnoreCase(mNorm)) {
				MerchantDuplicateCandidateDTO candidate = toCandidate(m, "EXACT", 1.0);
				candidateMap.put(m.getId(), candidate);
			}
		}

		// 2. Priority 2: Exact alias match
		LambdaQueryWrapper<MerchantAlias> aliasQuery = new LambdaQueryWrapper<>();
		aliasQuery.eq(MerchantAlias::getDeleted, 0);
		aliasQuery.eq(MerchantAlias::getNormalizedAlias, normalized);
		List<MerchantAlias> aliases = merchantAliasMapper.selectList(aliasQuery);

		for (MerchantAlias alias : aliases) {
			if (!candidateMap.containsKey(alias.getMerchantId())) {
				Merchant m = merchantMapper.selectById(alias.getMerchantId());
				if (m != null && (m.getDeleted() == null || m.getDeleted() == 0)) {
					MerchantDuplicateCandidateDTO candidate = toCandidate(m, "ALIAS", 0.98);
					candidateMap.put(m.getId(), candidate);
				}
			}
		}

		// 3. Priority 3: Fuzzy matching
		for (Merchant m : merchants) {
			if (candidateMap.containsKey(m.getId())) {
				continue;
			}
			String mNorm = (m.getNormalizedName() != null) ? m.getNormalizedName() : MerchantNormalizationUtil.normalize(m.getName());
			double similarity = MerchantNormalizationUtil.calculateSimilarity(normalized, mNorm);
			if (similarity >= FUZZY_THRESHOLD) {
				MerchantDuplicateCandidateDTO candidate = toCandidate(m, "FUZZY", similarity);
				candidateMap.put(m.getId(), candidate);
			}
		}

		List<MerchantDuplicateCandidateDTO> result = new ArrayList<>(candidateMap.values());
		result.sort((a, b) -> Double.compare(b.getSimilarityScore(), a.getSimilarityScore()));
		return result;
	}

	private MerchantDuplicateCandidateDTO toCandidate(Merchant m, String matchType, double score) {
		MerchantDuplicateCandidateDTO dto = new MerchantDuplicateCandidateDTO();
		dto.setId(m.getId());
		dto.setName(m.getName());
		dto.setNormalizedName(m.getNormalizedName());
		dto.setMatchType(matchType);
		dto.setSimilarityScore(Math.round(score * 100.0) / 100.0);
		dto.setIsVerified(m.getIsVerified());
		dto.setCountryId(m.getCountryId());
		dto.setIconLogo(m.getIconLogo());
		return dto;
	}
}
