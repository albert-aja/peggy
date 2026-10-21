package com.peggy.base.auth.controller;

import com.peggy.base.auth.converter.AuthCapabilityConverter;
import com.peggy.base.auth.entity.AuthCapability;
import com.peggy.base.auth.dto.AuthCapabilityDTO;
import com.peggy.base.auth.service.AuthCapabilityService;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD endpoints for {@code AuthCapability} (grantable permissions).
 */
@RestController
@RequestMapping("/api/auth/capabilities")
@RequiredArgsConstructor
public class AuthCapabilityController {

	private final AuthCapabilityService authCapabilityService;
	private final AuthCapabilityConverter authCapabilityConverter;

	@GetMapping
	public BaseResponse<List<AuthCapabilityDTO>> list() {
		List<AuthCapabilityDTO> result = authCapabilityService.list().stream()
				.map(authCapabilityConverter::toDto)
				.toList();
		return BaseResponse.ok(result);
	}

	@GetMapping("/{id}")
	public BaseResponse<AuthCapabilityDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(authCapabilityConverter.toDto(requireCapability(id)));
	}

	@PostMapping
	public BaseResponse<AuthCapabilityDTO> create(@Valid @RequestBody AuthCapabilityDTO dto) {
		dto.setId(null);
		AuthCapability entity = authCapabilityConverter.toEntity(dto);
		authCapabilityService.save(entity);
		return BaseResponse.ok(authCapabilityConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<AuthCapabilityDTO> update(@PathVariable Long id, @Valid @RequestBody AuthCapabilityDTO dto) {
		requireCapability(id);
		dto.setId(id);
		AuthCapability entity = authCapabilityConverter.toEntity(dto);
		authCapabilityService.updateById(entity);
		return BaseResponse.ok(authCapabilityConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		requireCapability(id);
		authCapabilityService.removeById(id);
		return BaseResponse.ok(null);
	}

	private AuthCapability requireCapability(Long id) {
		AuthCapability entity = authCapabilityService.getById(id);
		if (entity == null) {
			throw new BusinessException("AUTH_CAPABILITY_NOT_FOUND", "Capability not found: " + id);
		}
		return entity;
	}
}
