package com.peggy.business.pocket.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.infrastructure.cache.RedisKeyConstants;
import com.peggy.business.infrastructure.cache.RedisService;
import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.dto.PocketDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.concurrent.TimeUnit;

/**
 * Pocket endpoints, scoped to the caller identified by the trusted
 * {@code X-User-Id} header injected by api-gateway after JWT validation.
 * Features Redis caching for user pocket snapshots and eviction on updates.
 */
@RestController
@RequestMapping("/api/pockets")
@RequiredArgsConstructor
public class PocketController {

	private final PocketService pocketService;
	private final PocketConverter pocketConverter;
	private final RedisService redisService;

	@GetMapping
	public BaseResponse<List<PocketDTO>> list(@RequestHeader("X-User-Id") Long userId) {
		String cacheKey = String.format(RedisKeyConstants.USER_POCKETS_CACHE, userId);
		@SuppressWarnings("unchecked")
		List<PocketDTO> cached = (List<PocketDTO>) redisService.get(cacheKey);
		if (cached != null) {
			return BaseResponse.ok(cached);
		}

		List<PocketDTO> result = pocketService.listByUserId(userId).stream()
				.map(pocketConverter::toDto)
				.toList();
		redisService.setWithTtl(cacheKey, result, 10, TimeUnit.MINUTES);
		return BaseResponse.ok(result);
	}

	@GetMapping("/{id}")
	public BaseResponse<PocketDTO> getById(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		return BaseResponse.ok(pocketConverter.toDto(requireOwned(userId, id)));
	}

	@PostMapping
	public BaseResponse<PocketDTO> create(@RequestHeader("X-User-Id") Long userId, @Valid @RequestBody PocketDTO dto) {
		dto.setId(null);
		dto.setUserId(userId);
		PocketDTO created = pocketService.createPocketWithInvitees(userId, dto);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(created);
	}

	@PutMapping("/{id}")
	public BaseResponse<PocketDTO> update(
			@RequestHeader("X-User-Id") Long userId, @PathVariable Long id, @Valid @RequestBody PocketDTO dto) {
		requireOwned(userId, id);
		dto.setId(id);
		dto.setUserId(userId);
		Pocket entity = pocketConverter.toEntity(dto);
		pocketService.updateById(entity);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(pocketConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@RequestHeader("X-User-Id") Long userId, @PathVariable Long id) {
		requireOwned(userId, id);
		pocketService.removeById(id);
		redisService.evictUserPocketsCache(userId);
		return BaseResponse.ok(null);
	}

	private Pocket requireOwned(Long userId, Long id) {
		Pocket entity = pocketService.getById(id);
		if (entity == null || !entity.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found: " + id);
		}
		return entity;
	}
}
