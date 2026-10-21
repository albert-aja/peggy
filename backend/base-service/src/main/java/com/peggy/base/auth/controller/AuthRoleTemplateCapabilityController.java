package com.peggy.base.auth.controller;

import com.peggy.base.auth.converter.AuthRoleTemplateCapabilityConverter;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import com.peggy.base.auth.dto.AuthRoleTemplateCapabilityDTO;
import com.peggy.base.auth.service.AuthRoleTemplateCapabilityService;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD endpoints for {@code AuthRoleTemplateCapability}, the join table granting
 * an {@code AuthCapability} to an {@code AuthRoleTemplate}.
 */
@RestController
@RequestMapping("/api/auth/role-template-capabilities")
@RequiredArgsConstructor
public class AuthRoleTemplateCapabilityController {

	private final AuthRoleTemplateCapabilityService authRoleTemplateCapabilityService;
	private final AuthRoleTemplateCapabilityConverter authRoleTemplateCapabilityConverter;

	@GetMapping
	public BaseResponse<List<AuthRoleTemplateCapabilityDTO>> list(
			@RequestParam(required = false) Long roleTemplateId) {
		List<AuthRoleTemplateCapability> entities = roleTemplateId != null
				? authRoleTemplateCapabilityService.listByRoleTemplateId(roleTemplateId)
				: authRoleTemplateCapabilityService.list();

		List<AuthRoleTemplateCapabilityDTO> result = entities.stream()
				.map(authRoleTemplateCapabilityConverter::toDto)
				.toList();
		return BaseResponse.ok(result);
	}

	@GetMapping("/{id}")
	public BaseResponse<AuthRoleTemplateCapabilityDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(authRoleTemplateCapabilityConverter.toDto(requireGrant(id)));
	}

	@PostMapping
	public BaseResponse<AuthRoleTemplateCapabilityDTO> create(@Valid @RequestBody AuthRoleTemplateCapabilityDTO dto) {
		dto.setId(null);
		AuthRoleTemplateCapability entity = authRoleTemplateCapabilityConverter.toEntity(dto);
		authRoleTemplateCapabilityService.save(entity);
		return BaseResponse.ok(authRoleTemplateCapabilityConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		requireGrant(id);
		authRoleTemplateCapabilityService.removeById(id);
		return BaseResponse.ok(null);
	}

	private AuthRoleTemplateCapability requireGrant(Long id) {
		AuthRoleTemplateCapability entity = authRoleTemplateCapabilityService.getById(id);
		if (entity == null) {
			throw new BusinessException("AUTH_ROLE_TEMPLATE_CAPABILITY_NOT_FOUND", "Grant not found: " + id);
		}
		return entity;
	}
}
