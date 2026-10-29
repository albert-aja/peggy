package com.peggy.base.masterdata;

import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.MasterDataRequestConverter;
import com.peggy.base.masterdata.dto.*;
import com.peggy.base.masterdata.entity.*;
import com.peggy.base.masterdata.mapper.MasterDataRequestMapper;
import com.peggy.base.masterdata.mapper.MerchantAliasMapper;
import com.peggy.base.masterdata.mapper.PendingPocketIntentMapper;
import com.peggy.base.masterdata.service.*;
import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mapstruct.factory.Mappers;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MasterDataRequestServiceTest {

	@BeforeAll
	static void initTableInfo() {
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), MasterDataRequest.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), PendingPocketIntent.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), Merchant.class);
		TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new MybatisConfiguration(), ""), MerchantAlias.class);
	}

	@Mock
	private MasterDataRequestMapper masterDataRequestMapper;

	@Mock
	private PendingPocketIntentMapper pendingPocketIntentMapper;

	@Mock
	private MerchantAliasMapper merchantAliasMapper;

	@Mock
	private TicketNumberService ticketNumberService;

	@Mock
	private MerchantDuplicateService merchantDuplicateService;

	@Mock
	private PendingPocketIntentService pendingPocketIntentService;

	@Mock
	private CountryService countryService;

	@Mock
	private InstitutionService institutionService;

	@Mock
	private MerchantService merchantService;

	@Mock
	private MasterDataRevisionService revisionService;

	@Spy
	private MasterDataRequestConverter converter = Mappers.getMapper(MasterDataRequestConverter.class);

	@Spy
	private ObjectMapper objectMapper = new ObjectMapper();

	@InjectMocks
	private MasterDataRequestService requestService;

	@BeforeEach
	void setUp() {
		ReflectionTestUtils.setField(requestService, "baseMapper", masterDataRequestMapper);
	}

	@Test
	@DisplayName("createInstitutionRequest creates PENDING request and pending pocket intent in same transaction")
	void testCreateInstitutionRequestWithPendingPocket() {
		CreateInstitutionRequestDTO dto = new CreateInstitutionRequestDTO();
		dto.setName("Bank Jago");
		dto.setType("bank");
		dto.setCode("JAGO");
		dto.setCountryCode("ID");
		dto.setPocketPayload(Map.of("name", "Daily Expense", "currency", "IDR"));

		Country country = new Country();
		country.setId(10L);
		country.setIso2Code("ID");
		when(countryService.getByIso2Code("ID")).thenReturn(country);
		when(ticketNumberService.generateTicketCode("ID", "LOCAL", "INS")).thenReturn("ID-INS-00001");

		MasterDataRequestDTO result = requestService.createInstitutionRequest("user-100", dto);

		assertThat(result).isNotNull();
		assertThat(result.getTicketCode()).isEqualTo("ID-INS-00001");
		assertThat(result.getCategory()).isEqualTo("INS");
		assertThat(result.getRequestedName()).isEqualTo("Bank Jago");
		assertThat(result.getStatus()).isEqualTo("PENDING");

		verify(masterDataRequestMapper, times(1)).insert(any(MasterDataRequest.class));
		verify(pendingPocketIntentService, times(1)).createIntent(any(), eq("user-100"), eq(dto.getPocketPayload()));
	}

	@Test
	@DisplayName("createInstitutionRequest rejects invalid institution type")
	void testCreateInstitutionRequestInvalidType() {
		CreateInstitutionRequestDTO dto = new CreateInstitutionRequestDTO();
		dto.setName("Some Entity");
		dto.setType("invalid_type");

		assertThatThrownBy(() -> requestService.createInstitutionRequest("user-100", dto))
				.isInstanceOf(BusinessException.class)
				.hasMessageContaining("Invalid institution type");
	}

	@Test
	@DisplayName("createMerchantRequest records possible duplicates for reviewer assistance")
	void testCreateMerchantRequestWithDuplicates() {
		CreateMerchantRequestDTO dto = new CreateMerchantRequestDTO();
		dto.setName("Starbucks Cafe");
		dto.setCountryCode("ID");
		dto.setScope("LOCAL");

		Country country = new Country();
		country.setId(10L);
		when(countryService.getByIso2Code("ID")).thenReturn(country);
		when(ticketNumberService.generateTicketCode("ID", "LOCAL", "MRC")).thenReturn("ID-MRC-00002");

		MerchantDuplicateCandidateDTO candidate = new MerchantDuplicateCandidateDTO();
		candidate.setId(200L);
		candidate.setName("Starbucks");
		candidate.setSimilarityScore(0.85);

		when(merchantDuplicateService.findDuplicates(eq("Starbucks Cafe"), eq(10L), eq("LOCAL")))
				.thenReturn(List.of(candidate));

		MasterDataRequestDTO result = requestService.createMerchantRequest("user-100", dto);

		assertThat(result).isNotNull();
		assertThat(result.getTicketCode()).isEqualTo("ID-MRC-00002");
		assertThat(result.getCategory()).isEqualTo("MRC");

		verify(masterDataRequestMapper, times(1)).insert(argThat((MasterDataRequest req) ->
				req.getPossibleDuplicateId() != null && req.getPossibleDuplicateId().equals(200L)
		));
	}

	@Test
	@DisplayName("getUserRequestDetail enforces ownership isolation")
	void testGetUserRequestDetailForbiddenForOtherUser() {
		MasterDataRequest request = new MasterDataRequest();
		request.setId("req-1");
		request.setRequesterId("user-author");
		request.setDeleted(0);

		when(masterDataRequestMapper.selectById("req-1")).thenReturn(request);

		assertThatThrownBy(() -> requestService.getUserRequestDetail("unauthorized-user", "req-1"))
				.isInstanceOf(BusinessException.class)
				.hasMessageContaining("permission");
	}

	@Test
	@DisplayName("adminApprove throws CONFLICT when request already approved or processed concurrently")
	void testAdminApproveConflict() {
		when(masterDataRequestMapper.update(any(), any())).thenReturn(0);

		AdminReviewRequestDTO dto = new AdminReviewRequestDTO();
		dto.setReviewNotes("Looks good");

		assertThatThrownBy(() -> requestService.adminApprove("admin-1", "req-1", dto))
				.isInstanceOf(BusinessException.class)
				.hasMessageContaining("not in PENDING status");
	}

	@Test
	@DisplayName("adminApprove creates institution master data and triggers pending pocket intent")
	void testAdminApproveInstitution() {
		MasterDataRequest req = new MasterDataRequest();
		req.setId("req-ins");
		req.setCategory("INS");
		req.setRequestedName("Bank of Test");
		req.setPayload("{\"type\":\"bank\",\"code\":\"BOT\",\"iconLogo\":\"<svg viewBox='0 0 48 48' onload='bad()'><script>bad()</script><circle r='10'/></svg>\"}");
		req.setStatus("PROCESSING");
		req.setDeleted(0);

		when(masterDataRequestMapper.update(any(), any())).thenReturn(1);
		when(masterDataRequestMapper.selectById("req-ins")).thenReturn(req);

		Institution savedInstitution = new Institution();
		savedInstitution.setId(77L);
		savedInstitution.setName("Bank of Test");
		savedInstitution.setCode("BOT");

		doAnswer(invocation -> {
			Institution inst = invocation.getArgument(0);
			assertThat(inst.getIconLogo()).contains("viewBox=\"0 0 24 24\"").doesNotContain("bad", "script", "onload");
			inst.setId(77L);
			return true;
		}).when(institutionService).save(any(Institution.class));

		MasterDataRequestDetailDTO detail = requestService.adminApprove("admin-1", "req-ins", new AdminReviewRequestDTO());

		assertThat(detail).isNotNull();
		verify(institutionService, times(1)).save(any(Institution.class));
		verify(pendingPocketIntentService, times(1)).processIntentsForRequest("req-ins", 77L);
		assertThat(req.getStatus()).isEqualTo("DONE");
		assertThat(req.getResultEntityId()).isEqualTo("77");
		assertThat(req.getResultEntityType()).isEqualTo("INS");
	}

	@Test
	void testAdminApproveRejectsInvalidInstitutionIconBeforeMasterWrite() {
		MasterDataRequest req = new MasterDataRequest();
		req.setId("req-invalid-icon");
		req.setCategory("INS");
		req.setRequestedName("Bank");
		req.setPayload("{\"iconLogo\":\"<svg viewBox='0 0 24 24'><script/></svg>\"}");
		when(masterDataRequestMapper.update(any(), any())).thenReturn(1);
		when(masterDataRequestMapper.selectById(req.getId())).thenReturn(req);
		assertThatThrownBy(() -> requestService.adminApprove("admin-1", req.getId(), new AdminReviewRequestDTO()))
				.isInstanceOf(BusinessException.class);
		verifyNoInteractions(institutionService, pendingPocketIntentService);
	}

	@Test
	@DisplayName("adminReject cancels pending pocket intent with explanation")
	void testAdminRejectCancelsIntent() {
		MasterDataRequest req = new MasterDataRequest();
		req.setId("req-reject");
		req.setCategory("INS");
		req.setRequestedName("Suspicious Bank");
		req.setStatus("REJECTED");
		req.setDeleted(0);

		when(masterDataRequestMapper.update(any(), any())).thenReturn(1);
		when(masterDataRequestMapper.selectById("req-reject")).thenReturn(req);

		AdminReviewRequestDTO dto = new AdminReviewRequestDTO();
		dto.setRejectionReason("Institution does not exist");

		MasterDataRequestDetailDTO detail = requestService.adminReject("admin-1", "req-reject", dto);

		assertThat(detail).isNotNull();
		verify(pendingPocketIntentMapper, times(1)).update(any(), any());
		verifyNoInteractions(institutionService);
	}

	@Test
	@DisplayName("adminAddAlias creates merchant alias and marks request DONE")
	void testAdminAddAlias() {
		MasterDataRequest req = new MasterDataRequest();
		req.setId("req-mrc");
		req.setCategory("MRC");
		req.setRequestedName("Starbucks Kiosk");
		req.setNormalizedName("starbucks kiosk");
		req.setStatus("PROCESSING");
		req.setDeleted(0);

		Merchant existing = new Merchant();
		existing.setId(300L);
		existing.setName("Starbucks Coffee");
		existing.setDeleted(0);

		when(merchantService.getById(300L)).thenReturn(existing);
		when(masterDataRequestMapper.update(any(), any())).thenReturn(1);
		when(masterDataRequestMapper.selectById("req-mrc")).thenReturn(req);

		MasterDataRequestDetailDTO detail = requestService.adminAddAlias("admin-1", "req-mrc", 300L, "Merged as alias");

		assertThat(detail).isNotNull();
		verify(merchantAliasMapper, times(1)).insert(argThat((MerchantAlias alias) ->
				alias.getMerchantId().equals(300L) &&
				alias.getAlias().equals("Starbucks Kiosk") &&
				alias.getNormalizedAlias().equals("starbucks kiosk")
		));
		assertThat(req.getStatus()).isEqualTo("DONE");
		assertThat(req.getResultEntityId()).isEqualTo("300");
	}
}
