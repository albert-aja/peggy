package com.peggy.base.auth.controller;

import com.peggy.base.auth.converter.AuthRoleTemplateConverter;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import com.peggy.base.auth.dto.AuthRoleTemplateDTO;
import com.peggy.base.auth.service.AuthRoleTemplateService;
import com.peggy.base.common.exception.BusinessException;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD endpoints for {@code AuthRoleTemplate} (named bundles of capabilities).
 */
@RestController
@RequestMapping("/api/auth/role-templates")
@RequiredArgsConstructor
public class AuthRoleTemplateController {

	private final AuthRoleTemplateService authRoleTemplateService;
	private final AuthRoleTemplateConverter authRoleTemplateConverter;

	@GetMapping
	public BaseResponse<List<AuthRoleTemplateDTO>> list() {
		List<AuthRoleTemplateDTO> result = authRoleTemplateService.list().stream()
				.map(authRoleTemplateConverter::toDto)
				.toList();
		return BaseResponse.ok(result);
	}

	@GetMapping("/{id}")
	public BaseResponse<AuthRoleTemplateDTO> getById(@PathVariable Long id) {
		return BaseResponse.ok(authRoleTemplateConverter.toDto(requireRoleTemplate(id)));
	}

	@PostMapping
	public BaseResponse<AuthRoleTemplateDTO> create(@Valid @RequestBody AuthRoleTemplateDTO dto) {
		dto.setId(null);
		AuthRoleTemplate entity = authRoleTemplateConverter.toEntity(dto);
		authRoleTemplateService.save(entity);
		return BaseResponse.ok(authRoleTemplateConverter.toDto(entity));
	}

	@PutMapping("/{id}")
	public BaseResponse<AuthRoleTemplateDTO> update(@PathVariable Long id, @Valid @RequestBody AuthRoleTemplateDTO dto) {
		requireRoleTemplate(id);
		dto.setId(id);
		AuthRoleTemplate entity = authRoleTemplateConverter.toEntity(dto);
		authRoleTemplateService.updateById(entity);
		return BaseResponse.ok(authRoleTemplateConverter.toDto(entity));
	}

	@DeleteMapping("/{id}")
	public BaseResponse<Void> delete(@PathVariable Long id) {
		requireRoleTemplate(id);
		authRoleTemplateService.removeById(id);
		return BaseResponse.ok(null);
	}

	private AuthRoleTemplate requireRoleTemplate(Long id) {
		AuthRoleTemplate entity = authRoleTemplateService.getById(id);
		if (entity == null) {
			throw new BusinessException("AUTH_ROLE_TEMPLATE_NOT_FOUND", "Role template not found: " + id);
		}
		return entity;
	}
}
