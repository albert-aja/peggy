package com.peggy.base.masterdata;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.masterdata.dto.MerchantDuplicateCandidateDTO;
import com.peggy.base.masterdata.entity.Merchant;
import com.peggy.base.masterdata.entity.MerchantAlias;
import com.peggy.base.masterdata.mapper.MerchantAliasMapper;
import com.peggy.base.masterdata.mapper.MerchantMapper;
import com.peggy.base.masterdata.service.MerchantDuplicateService;
import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Collections;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class MerchantDuplicateServiceTest {

	@BeforeAll
	static void initTableInfo() {
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), Merchant.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), MerchantAlias.class);
	}

	@Mock
	private MerchantMapper merchantMapper;

	@Mock
	private MerchantAliasMapper merchantAliasMapper;

	@InjectMocks
	private MerchantDuplicateService duplicateService;

	private Merchant starbucks;
	private Merchant mcdonalds;

	@BeforeEach
	void setUp() {
		starbucks = new Merchant();
		starbucks.setId(101L);
		starbucks.setName("Starbucks Coffee");
		starbucks.setNormalizedName("starbucks coffee");
		starbucks.setCountryId(1L);
		starbucks.setDeleted(0);

		mcdonalds = new Merchant();
		mcdonalds.setId(102L);
		mcdonalds.setName("McDonald's");
		mcdonalds.setNormalizedName("mcdonald s");
		mcdonalds.setCountryId(1L);
		mcdonalds.setDeleted(0);
	}

	@Test
	@DisplayName("Exact normalized name match returns EXACT match type with score 1.0")
	void testExactNormalizedMatch() {
		when(merchantMapper.selectList(any())).thenReturn(List.of(starbucks, mcdonalds));
		when(merchantAliasMapper.selectList(any())).thenReturn(Collections.emptyList());

		List<MerchantDuplicateCandidateDTO> duplicates = duplicateService.findDuplicates(
				"Starbucks Coffee!", 1L, "LOCAL");

		assertThat(duplicates).isNotEmpty();
		MerchantDuplicateCandidateDTO top = duplicates.get(0);
		assertThat(top.getId()).isEqualTo(101L);
		assertThat(top.getMatchType()).isEqualTo("EXACT");
		assertThat(top.getSimilarityScore()).isEqualTo(1.0);
	}

	@Test
	@DisplayName("Alias match detects merchant via registered alias")
	void testAliasMatch() {
		when(merchantMapper.selectList(any())).thenReturn(List.of(starbucks, mcdonalds));

		MerchantAlias alias = new MerchantAlias();
		alias.setId("alias-1");
		alias.setMerchantId(101L);
		alias.setAlias("Sbux");
		alias.setNormalizedAlias("sbux");
		alias.setDeleted(0);

		when(merchantAliasMapper.selectList(any())).thenReturn(List.of(alias));
		when(merchantMapper.selectById(101L)).thenReturn(starbucks);

		List<MerchantDuplicateCandidateDTO> duplicates = duplicateService.findDuplicates("sbux", 1L, "LOCAL");

		assertThat(duplicates).isNotEmpty();
		MerchantDuplicateCandidateDTO candidate = duplicates.stream()
				.filter(c -> "ALIAS".equals(c.getMatchType()))
				.findFirst()
				.orElse(null);

		assertThat(candidate).isNotNull();
		assertThat(candidate.getId()).isEqualTo(101L);
		assertThat(candidate.getSimilarityScore()).isGreaterThanOrEqualTo(0.95);
	}

	@Test
	@DisplayName("Fuzzy matching suggests plausible candidate above threshold without automatic merging")
	void testFuzzyMatchAboveThreshold() {
		when(merchantMapper.selectList(any())).thenReturn(List.of(starbucks, mcdonalds));
		when(merchantAliasMapper.selectList(any())).thenReturn(Collections.emptyList());

		// "Starbuck Coffe" is a typo of "Starbucks Coffee"
		List<MerchantDuplicateCandidateDTO> duplicates = duplicateService.findDuplicates(
				"Starbuck Coffe", 1L, "LOCAL");

		assertThat(duplicates).isNotEmpty();
		MerchantDuplicateCandidateDTO candidate = duplicates.get(0);
		assertThat(candidate.getId()).isEqualTo(101L);
		assertThat(candidate.getMatchType()).isEqualTo("FUZZY");
		assertThat(candidate.getSimilarityScore()).isGreaterThanOrEqualTo(0.65);
	}

	@Test
	@DisplayName("Distinct merchant names return no duplicate candidates")
	void testDistinctNamesReturnNoDuplicates() {
		when(merchantMapper.selectList(any())).thenReturn(List.of(starbucks, mcdonalds));
		when(merchantAliasMapper.selectList(any())).thenReturn(Collections.emptyList());

		List<MerchantDuplicateCandidateDTO> duplicates = duplicateService.findDuplicates(
				"Unrelated Bookstore", 1L, "LOCAL");

		assertThat(duplicates).isEmpty();
	}
}
