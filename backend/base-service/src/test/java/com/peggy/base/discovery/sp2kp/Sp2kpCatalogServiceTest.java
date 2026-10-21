package com.peggy.base.discovery.sp2kp;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.discovery.sp2kp.config.Sp2kpDiscoveryProperties;
import com.peggy.base.discovery.sp2kp.converter.Sp2kpDiscoveryConverter;
import com.peggy.base.discovery.sp2kp.dto.DiscoveredCandidate;
import com.peggy.base.discovery.sp2kp.entity.*;
import com.peggy.base.discovery.sp2kp.enums.*;
import com.peggy.base.discovery.sp2kp.mapper.*;
import com.peggy.base.discovery.sp2kp.service.*;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class Sp2kpCatalogServiceTest {

	@BeforeAll
	static void initTableInfo() {
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), ApiDiscoveryRun.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), ApiDiscoveryAsset.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), ApiEndpointCatalog.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), ApiEndpointObservation.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), ApiEndpointChangeEvent.class);
	}

	private Sp2kpDiscoveryProperties properties;
	private Sp2kpDiscoveryConverter converter;
	private ObjectMapper objectMapper;

	@Mock
	private Sp2kpAssetCrawlerService assetCrawlerService;

	@Mock
	private Sp2kpJsExtractorService jsExtractorService;

	@Mock
	private Sp2kpHarImportService harImportService;

	@Mock
	private Sp2kpCandidateGeneratorService candidateGeneratorService;

	@Mock
	private Sp2kpEndpointValidatorService validatorService;

	@Mock
	private ApiDiscoveryRunMapper runMapper;

	@Mock
	private ApiDiscoveryAssetMapper assetMapper;

	@Mock
	private ApiEndpointCatalogMapper catalogMapper;

	@Mock
	private ApiEndpointObservationMapper observationMapper;

	@Mock
	private ApiEndpointChangeEventMapper changeEventMapper;

	private Sp2kpCatalogService catalogService;

	@BeforeEach
	void setUp() {
		properties = new Sp2kpDiscoveryProperties();
		objectMapper = new ObjectMapper();
		converter = new Sp2kpDiscoveryConverter(objectMapper);

		catalogService = new Sp2kpCatalogService(
				properties,
				assetCrawlerService,
				jsExtractorService,
				harImportService,
				candidateGeneratorService,
				validatorService,
				converter,
				runMapper,
				assetMapper,
				catalogMapper,
				observationMapper,
				changeEventMapper
		);
	}

	@Test
	@DisplayName("Should insert new endpoint and record NEW_ENDPOINT change event on first discovery")
	void testUpsertNewCandidate() {
		when(catalogMapper.selectOne(any())).thenReturn(null);

		DiscoveredCandidate candidate = DiscoveredCandidate.builder()
				.host("api-sp2kp.kemendag.go.id")
				.path("/report/api/commodity/list")
				.httpMethod("GET")
				.discoverySource(DiscoverySource.FRONTEND_ASSET)
				.confidence(ConfidenceLevel.HIGH)
				.requestContentType("application/json")
				.queryParameters(List.of("category_id"))
				.evidenceSummary("GET /report/api/commodity/list in app.js")
				.build();

		Sp2kpCatalogService.UpsertResult result = catalogService.upsertCandidate(candidate, "run-100");

		assertThat(result.isCreated()).isTrue();
		assertThat(result.changesRecorded()).isEqualTo(1);

		verify(catalogMapper, times(1)).insert(any(ApiEndpointCatalog.class));
		verify(observationMapper, times(1)).insert(any(ApiEndpointObservation.class));

		ArgumentCaptor<ApiEndpointChangeEvent> eventCaptor = ArgumentCaptor.forClass(ApiEndpointChangeEvent.class);
		verify(changeEventMapper, times(1)).insert(eventCaptor.capture());
		assertThat(eventCaptor.getValue().getChangeType()).isEqualTo(ChangeType.NEW_ENDPOINT.name());
	}

	@Test
	@DisplayName("Should detect parameter and status changes on existing endpoint")
	void testUpsertExistingCandidateWithChanges() {
		ApiEndpointCatalog existing = ApiEndpointCatalog.builder()
				.id("ep-1")
				.host("api-sp2kp.kemendag.go.id")
				.path("/report/api/commodity/list")
				.httpMethod("GET")
				.discoverySource(DiscoverySource.FRONTEND_ASSET.name())
				.verificationStatus(VerificationStatus.UNVERIFIED.name())
				.confidence(ConfidenceLevel.MEDIUM.name())
				.queryParameters("[\"category_id\"]")
				.lastHttpStatus(200)
				.lifecycleStatus(LifecycleStatus.ACTIVE.name())
				.build();

		when(catalogMapper.selectOne(any())).thenReturn(existing);

		DiscoveredCandidate updatedCandidate = DiscoveredCandidate.builder()
				.host("api-sp2kp.kemendag.go.id")
				.path("/report/api/commodity/list")
				.httpMethod("GET")
				.discoverySource(DiscoverySource.FRONTEND_ASSET)
				.confidence(ConfidenceLevel.HIGH)
				.queryParameters(List.of("category_id", "sort_by")) // new param added!
				.httpStatus(200)
				.evidenceSummary("Updated in bundle")
				.build();

		Sp2kpCatalogService.UpsertResult result = catalogService.upsertCandidate(updatedCandidate, "run-101");

		assertThat(result.isCreated()).isFalse();
		assertThat(result.changesRecorded()).isEqualTo(1);

		verify(catalogMapper, times(1)).updateById(existing);
		verify(observationMapper, times(1)).insert(any(ApiEndpointObservation.class));

		ArgumentCaptor<ApiEndpointChangeEvent> eventCaptor = ArgumentCaptor.forClass(ApiEndpointChangeEvent.class);
		verify(changeEventMapper, times(1)).insert(eventCaptor.capture());
		assertThat(eventCaptor.getValue().getChangeType()).isEqualTo(ChangeType.PARAMETER_CHANGE.name());
	}

	@Test
	@DisplayName("Should seed the known perbandingan-harga endpoint if absent from catalog")
	void testSeedKnownEndpointIfAbsent() {
		when(catalogMapper.selectOne(any())).thenReturn(null);

		catalogService.seedKnownEndpointIfAbsent();

		ArgumentCaptor<ApiEndpointCatalog> captor = ArgumentCaptor.forClass(ApiEndpointCatalog.class);
		verify(catalogMapper, times(1)).insert(captor.capture());

		ApiEndpointCatalog inserted = captor.getValue();
		assertThat(inserted.getPath()).isEqualTo("/report/api/average-price/generate-perbandingan-harga");
		assertThat(inserted.getHttpMethod()).isEqualTo("POST");
		assertThat(inserted.getRequestContentType()).isEqualTo("multipart/form-data");
		assertThat(inserted.getVerificationStatus()).isEqualTo(VerificationStatus.UNVERIFIED.name());
	}
}
