package com.peggy.base.auth.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;

import java.util.List;

/**
 * Service contract for {@code AuthRoleTemplateCapability}.
 */
public interface AuthRoleTemplateCapabilityService extends IService<AuthRoleTemplateCapability> {

	/**
	 * Lists all capability grants for a given role template.
	 */
	List<AuthRoleTemplateCapability> listByRoleTemplateId(Long roleTemplateId);
}
