package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.base.masterdata.converter.MasterDataRequestConverter;
import com.peggy.base.masterdata.dto.*;
import com.peggy.base.masterdata.entity.*;
import com.peggy.base.masterdata.mapper.MerchantAliasMapper;
import com.peggy.base.masterdata.mapper.MasterDataRequestMapper;
import com.peggy.base.masterdata.mapper.PendingPocketIntentMapper;
import com.peggy.base.masterdata.util.MerchantNormalizationUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class MasterDataRequestService extends ServiceImpl<MasterDataRequestMapper, MasterDataRequest> {

	private static final Set<String> ALLOWED_INSTITUTION_TYPES = Set.of("bank", "ewallet", "cash", "other");

	private final MasterDataRequestMapper masterDataRequestMapper;
	private final PendingPocketIntentMapper pendingPocketIntentMapper;
	private final MerchantAliasMapper merchantAliasMapper;
	private final TicketNumberService ticketNumberService;
	private final MerchantDuplicateService merchantDuplicateService;
	private final PendingPocketIntentService pendingPocketIntentService;
	private final CountryService countryService;
	private final InstitutionService institutionService;
	private final MerchantService merchantService;
	private final MasterDataRequestConverter converter;
	private final ObjectMapper objectMapper;
	private final MasterDataRevisionService revisionService;

	/**
	 * Creates an institution master data request and, if pocket form data was provided inline,
	 * creates the associated pending pocket intent within the same transaction.
	 */
	@Transactional(rollbackFor = Exception.class)
	public MasterDataRequestDTO createInstitutionRequest(String requesterId, CreateInstitutionRequestDTO dto) {
		if (requesterId == null || requesterId.isBlank()) {
			throw new BusinessException("UNAUTHORIZED", "Authenticated user required");
		}
		if (dto.getName() == null || dto.getName().trim().isEmpty()) {
			throw new BusinessException("INVALID_REQUEST", "Institution name is required");
		}

		String type = (dto.getType() != null && !dto.getType().isBlank()) ? dto.getType().trim().toLowerCase() : "bank";
		if (!ALLOWED_INSTITUTION_TYPES.contains(type)) {
			throw new BusinessException("INVALID_INSTITUTION_TYPE", "Invalid institution type: " + type);
		}

		String countryCode = (dto.getCountryCode() != null && !dto.getCountryCode().isBlank()) ? dto.getCountryCode().trim().toUpperCase() : "ID";
		Country country = countryService.getByIso2Code(countryCode);
		Long countryId = (country != null) ? country.getId() : null;

		String ticketCode = ticketNumberService.generateTicketCode(countryCode, "LOCAL", "INS");

		MasterDataRequest request = new MasterDataRequest();
		request.setId(UUID.randomUUID().toString());
		request.setTicketCode(ticketCode);
		request.setCategory("INS");
		request.setScope("LOCAL");
		request.setCountryCode(countryCode);
		request.setCountryId(countryId);
		request.setRequestedName(dto.getName().trim());
		request.setNormalizedName(MerchantNormalizationUtil.normalize(dto.getName()));
		request.setStatus("PENDING");
		request.setRequesterId(requesterId);

		Map<String, Object> payloadMap = new HashMap<>();
		payloadMap.put("type", type);
		if (dto.getCode() != null) payloadMap.put("code", dto.getCode().trim());
		if (dto.getIconLogo() != null) payloadMap.put("iconLogo", dto.getIconLogo().trim());

		try {
			request.setPayload(objectMapper.writeValueAsString(payloadMap));
		} catch (Exception e) {
			log.error("Failed to serialize request payload", e);
		}

		masterDataRequestMapper.insert(request);

		// If inline pocket creation form data is present, create PendingPocketIntent in the same transaction
		if (dto.getPocketPayload() != null && !dto.getPocketPayload().isEmpty()) {
			pendingPocketIntentService.createIntent(request.getId(), requesterId, dto.getPocketPayload());
		}

		return converter.toDto(request);
	}

	/**
	 * Creates a merchant master data request with duplicate candidate detection.
	 */
	@Transactional(rollbackFor = Exception.class)
	public MasterDataRequestDTO createMerchantRequest(String requesterId, CreateMerchantRequestDTO dto) {
		if (requesterId == null || requesterId.isBlank()) {
			throw new BusinessException("UNAUTHORIZED", "Authenticated user required");
		}
		if (dto.getName() == null || dto.getName().trim().isEmpty()) {
			throw new BusinessException("INVALID_REQUEST", "Merchant name is required");
		}

		String scope = ("GLB".equalsIgnoreCase(dto.getScope())) ? "GLB" : "LOCAL";
		String countryCode = ("GLB".equals(scope)) ? null : (dto.getCountryCode() != null ? dto.getCountryCode().trim().toUpperCase() : "ID");
		Country country = (countryCode != null) ? countryService.getByIso2Code(countryCode) : null;
		Long countryId = (country != null) ? country.getId() : null;

		String normalized = MerchantNormalizationUtil.normalize(dto.getName());
		String ticketCode = ticketNumberService.generateTicketCode(countryCode, scope, "MRC");

		MasterDataRequest request = new MasterDataRequest();
		request.setId(UUID.randomUUID().toString());
		request.setTicketCode(ticketCode);
		request.setCategory("MRC");
		request.setScope(scope);
		request.setCountryCode(countryCode);
		request.setCountryId(countryId);
		request.setRequestedName(dto.getName().trim());
		request.setNormalizedName(normalized);
		request.setStatus("PENDING");
		request.setRequesterId(requesterId);

		// Detect duplicates for reviewer assistance
		List<MerchantDuplicateCandidateDTO> duplicates = merchantDuplicateService.findDuplicates(dto.getName(), countryId, scope);
		if (!duplicates.isEmpty()) {
			request.setPossibleDuplicateId(duplicates.get(0).getId());
		}

		Map<String, Object> payloadMap = new HashMap<>();
		if (dto.getCategoryId() != null) payloadMap.put("categoryId", dto.getCategoryId());
		if (dto.getSubcategoryId() != null) payloadMap.put("subcategoryId", dto.getSubcategoryId());
		if (dto.getIconLogo() != null) payloadMap.put("iconLogo", dto.getIconLogo().trim());

		try {
			request.setPayload(objectMapper.writeValueAsString(payloadMap));
		} catch (Exception e) {
			log.error("Failed to serialize merchant payload", e);
		}

		masterDataRequestMapper.insert(request);
		return converter.toDto(request);
	}

	/**
	 * Lists requests submitted by the authenticated user.
	 */
	public List<MasterDataRequestDTO> listUserRequests(String requesterId) {
		LambdaQueryWrapper<MasterDataRequest> query = new LambdaQueryWrapper<>();
		query.eq(MasterDataRequest::getRequesterId, requesterId)
				.eq(MasterDataRequest::getDeleted, 0)
				.orderByDesc(MasterDataRequest::getCreateTime);

		return masterDataRequestMapper.selectList(query).stream()
				.map(converter::toDto)
				.toList();
	}

	/**
	 * Gets a specific request for the authenticated user, enforcing strict ownership isolation.
	 */
	public MasterDataRequestDetailDTO getUserRequestDetail(String requesterId, String id) {
		MasterDataRequest request = masterDataRequestMapper.selectById(id);
		if (request == null || (request.getDeleted() != null && request.getDeleted() != 0)) {
			throw new BusinessException("NOT_FOUND", "Request not found: " + id);
		}
		if (!request.getRequesterId().equals(requesterId)) {
			throw new BusinessException("FORBIDDEN", "You do not have permission to view this request");
		}

		MasterDataRequestDetailDTO detail = converter.toDetailDto(request);

		// Attach pending pocket intent if this was an institution request
		if ("INS".equalsIgnoreCase(request.getCategory())) {
			PendingPocketIntent intent = pendingPocketIntentService.getByRequestId(request.getId());
			if (intent != null) {
				detail.setPendingIntent(converter.toIntentDto(intent));
			}
		}

		return detail;
	}

	/**
	 * Paginated admin listing with filtering by status, category, country, and search keyword.
	 */
	public Page<MasterDataRequestDTO> adminPageRequests(
			long page,
			long size,
			String status,
			String category,
			String countryCode,
			String search) {

		Page<MasterDataRequest> pageParam = new Page<>(page, size);
		LambdaQueryWrapper<MasterDataRequest> query = new LambdaQueryWrapper<>();
		query.eq(MasterDataRequest::getDeleted, 0);

		if (status != null && !status.isBlank() && !"ALL".equalsIgnoreCase(status)) {
			query.eq(MasterDataRequest::getStatus, status.trim().toUpperCase());
		}
		if (category != null && !category.isBlank() && !"ALL".equalsIgnoreCase(category)) {
			query.eq(MasterDataRequest::getCategory, category.trim().toUpperCase());
		}
		if (countryCode != null && !countryCode.isBlank()) {
			query.eq(MasterDataRequest::getCountryCode, countryCode.trim().toUpperCase());
		}
		if (search != null && !search.isBlank()) {
			String trimmed = search.trim();
			query.and(q -> q.like(MasterDataRequest::getTicketCode, trimmed)
					.or().like(MasterDataRequest::getRequestedName, trimmed));
		}

		query.orderByDesc(MasterDataRequest::getCreateTime);
		Page<MasterDataRequest> result = masterDataRequestMapper.selectPage(pageParam, query);

		Page<MasterDataRequestDTO> dtoPage = new Page<>(result.getCurrent(), result.getSize(), result.getTotal());
		dtoPage.setRecords(result.getRecords().stream().map(converter::toDto).toList());
		return dtoPage;
	}

	/**
	 * Admin request detail view, including candidate duplicates and intent status.
	 */
	public MasterDataRequestDetailDTO adminGetDetail(String id) {
		MasterDataRequest request = masterDataRequestMapper.selectById(id);
		if (request == null || (request.getDeleted() != null && request.getDeleted() != 0)) {
			throw new BusinessException("NOT_FOUND", "Request not found: " + id);
		}

		MasterDataRequestDetailDTO detail = converter.toDetailDto(request);

		if ("MRC".equalsIgnoreCase(request.getCategory())) {
			detail.setPossibleDuplicates(merchantDuplicateService.findDuplicates(
					request.getRequestedName(), request.getCountryId(), request.getScope()
			));
		} else if ("INS".equalsIgnoreCase(request.getCategory())) {
			PendingPocketIntent intent = pendingPocketIntentService.getByRequestId(request.getId());
			if (intent != null) {
				detail.setPendingIntent(converter.toIntentDto(intent));
			}
		}

		return detail;
	}

	/**
	 * Admin approval with concurrency protection against double-review.
	 */
	@Transactional(rollbackFor = Exception.class)
	public MasterDataRequestDetailDTO adminApprove(String reviewerId, String id, AdminReviewRequestDTO dto) {
		// Atomic status transition from PENDING -> PROCESSING to prevent concurrent approvals
		LambdaUpdateWrapper<MasterDataRequest> updateWrapper = new LambdaUpdateWrapper<>();
		updateWrapper.eq(MasterDataRequest::getId, id)
				.eq(MasterDataRequest::getStatus, "PENDING")
				.set(MasterDataRequest::getStatus, "PROCESSING")
				.set(MasterDataRequest::getReviewerId, reviewerId)
				.set(MasterDataRequest::getReviewNotes, dto != null ? dto.getReviewNotes() : null)
				.set(MasterDataRequest::getUpdateTime, LocalDateTime.now());

		int updated = masterDataRequestMapper.update(null, updateWrapper);
		if (updated == 0) {
			throw new BusinessException("CONFLICT", "Request is not in PENDING status or has already been reviewed");
		}

		MasterDataRequest request = masterDataRequestMapper.selectById(id);

		if ("INS".equalsIgnoreCase(request.getCategory())) {
			// Extract institution payload
			Map<String, Object> payload = parsePayload(request.getPayload());
			String type = (String) payload.getOrDefault("type", "bank");
			String code = (String) payload.getOrDefault("code", request.getRequestedName().replaceAll("\\s+", "").toUpperCase());
			String iconLogo = (String) payload.get("iconLogo");

			Institution institution = new Institution();
			institution.setName(request.getRequestedName());
			institution.setCode(code);
			institution.setType(type);
			institution.setIconLogo(com.peggy.base.masterdata.support.SvgIconSanitizer.sanitizeReference(iconLogo));
			institutionService.save(institution);
			revisionService.recordChange(MasterDataRevisionService.INSTITUTION, institution.getId(),
					MasterDataRevisionService.CREATE, null, institution, request.getReviewerId());

			request.setStatus("DONE");
			request.setResultEntityType("INS");
			request.setResultEntityId(institution.getId().toString());
			request.setUpdateTime(LocalDateTime.now());
			masterDataRequestMapper.updateById(request);

			// Trigger automatic processing of linked pending pocket intents
			pendingPocketIntentService.processIntentsForRequest(request.getId(), institution.getId());

		} else if ("MRC".equalsIgnoreCase(request.getCategory())) {
			Map<String, Object> payload = parsePayload(request.getPayload());
			Long categoryId = payload.get("categoryId") != null ? Long.valueOf(payload.get("categoryId").toString()) : null;
			Long subcategoryId = payload.get("subcategoryId") != null ? Long.valueOf(payload.get("subcategoryId").toString()) : null;
			String iconLogo = (String) payload.get("iconLogo");

			Merchant merchant = new Merchant();
			merchant.setName(request.getRequestedName());
			merchant.setNormalizedName(request.getNormalizedName());
			merchant.setCategoryId(categoryId);
			merchant.setSubcategoryId(subcategoryId);
			merchant.setCountryId(request.getCountryId());
			merchant.setIconLogo(iconLogo);
			merchant.setIsVerified(true);
			merchant.setPopularityScore(10);
			merchantService.save(merchant);
			revisionService.recordChange(MasterDataRevisionService.MERCHANT, merchant.getId(),
					MasterDataRevisionService.CREATE, null, merchant, request.getReviewerId());

			request.setStatus("DONE");
			request.setResultEntityType("MRC");
			request.setResultEntityId(merchant.getId().toString());
			request.setUpdateTime(LocalDateTime.now());
			masterDataRequestMapper.updateById(request);
		}

		return adminGetDetail(id);
	}

	/**
	 * Admin rejection with concurrency protection.
	 */
	@Transactional(rollbackFor = Exception.class)
	public MasterDataRequestDetailDTO adminReject(String reviewerId, String id, AdminReviewRequestDTO dto) {
		String reason = (dto != null && dto.getRejectionReason() != null) ? dto.getRejectionReason() : "Rejected by reviewer";

		LambdaUpdateWrapper<MasterDataRequest> updateWrapper = new LambdaUpdateWrapper<>();
		updateWrapper.eq(MasterDataRequest::getId, id)
				.eq(MasterDataRequest::getStatus, "PENDING")
				.set(MasterDataRequest::getStatus, "REJECTED")
				.set(MasterDataRequest::getReviewerId, reviewerId)
				.set(MasterDataRequest::getRejectionReason, reason)
				.set(MasterDataRequest::getReviewNotes, dto != null ? dto.getReviewNotes() : null)
				.set(MasterDataRequest::getUpdateTime, LocalDateTime.now());

		int updated = masterDataRequestMapper.update(null, updateWrapper);
		if (updated == 0) {
			throw new BusinessException("CONFLICT", "Request is not in PENDING status or has already been reviewed");
		}

		// Cancel linked pending pocket intent(s)
		LambdaUpdateWrapper<PendingPocketIntent> intentCancel = new LambdaUpdateWrapper<>();
		intentCancel.eq(PendingPocketIntent::getRequestId, id)
				.eq(PendingPocketIntent::getStatus, "WAITING")
				.set(PendingPocketIntent::getStatus, "CANCELLED")
				.set(PendingPocketIntent::getErrorMessage, "Institution request rejected: " + reason)
				.set(PendingPocketIntent::getUpdateTime, LocalDateTime.now());
		pendingPocketIntentMapper.update(null, intentCancel);

		return adminGetDetail(id);
	}

	/**
	 * Admin maps the requested merchant name as an alias of an existing merchant.
	 */
	@Transactional(rollbackFor = Exception.class)
	public MasterDataRequestDetailDTO adminAddAlias(String reviewerId, String id, Long existingMerchantId, String reviewNotes) {
		if (existingMerchantId == null) {
			throw new BusinessException("INVALID_MERCHANT", "Target merchant ID is required for adding alias");
		}

		Merchant targetMerchant = merchantService.getById(existingMerchantId);
		if (targetMerchant == null || (targetMerchant.getDeleted() != null && targetMerchant.getDeleted() != 0)) {
			throw new BusinessException("NOT_FOUND", "Target merchant not found with ID: " + existingMerchantId);
		}

		LambdaUpdateWrapper<MasterDataRequest> updateWrapper = new LambdaUpdateWrapper<>();
		updateWrapper.eq(MasterDataRequest::getId, id)
				.eq(MasterDataRequest::getStatus, "PENDING")
				.set(MasterDataRequest::getStatus, "PROCESSING")
				.set(MasterDataRequest::getReviewerId, reviewerId)
				.set(MasterDataRequest::getUpdateTime, LocalDateTime.now());

		int updated = masterDataRequestMapper.update(null, updateWrapper);
		if (updated == 0) {
			throw new BusinessException("CONFLICT", "Request is not in PENDING status or has already been reviewed");
		}

		MasterDataRequest request = masterDataRequestMapper.selectById(id);

		// Insert into merchant_aliases
		MerchantAlias alias = new MerchantAlias();
		alias.setId(UUID.randomUUID().toString());
		alias.setMerchantId(existingMerchantId);
		alias.setAlias(request.getRequestedName());
		alias.setNormalizedAlias(request.getNormalizedName());
		merchantAliasMapper.insert(alias);

		request.setStatus("DONE");
		request.setResultEntityType("MRC");
		request.setResultEntityId(existingMerchantId.toString());
		request.setReviewNotes((reviewNotes != null && !reviewNotes.isBlank())
				? reviewNotes
				: "Mapped as alias of merchant #" + existingMerchantId + " (" + targetMerchant.getName() + ")");
		request.setUpdateTime(LocalDateTime.now());
		masterDataRequestMapper.updateById(request);

		return adminGetDetail(id);
	}

	private Map<String, Object> parsePayload(String json) {
		if (json == null || json.isBlank()) {
			return Collections.emptyMap();
		}
		try {
			return objectMapper.readValue(json, new TypeReference<Map<String, Object>>() {});
		} catch (Exception e) {
			log.error("Failed to parse request payload JSON", e);
			return Collections.emptyMap();
		}
	}
}
