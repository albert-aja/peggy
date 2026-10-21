package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import com.peggy.base.auth.mapper.AuthRoleTemplateCapabilityMapper;
import com.peggy.base.auth.service.AuthRoleTemplateCapabilityService;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Default implementation of {@link AuthRoleTemplateCapabilityService}.
 */
@Service
public class AuthRoleTemplateCapabilityServiceImpl extends ServiceImpl<AuthRoleTemplateCapabilityMapper, AuthRoleTemplateCapability> implements AuthRoleTemplateCapabilityService {

	@Override
	public List<AuthRoleTemplateCapability> listByRoleTemplateId(Long roleTemplateId) {
		return lambdaQuery()
				.eq(AuthRoleTemplateCapability::getRoleTemplateId, roleTemplateId)
				.list();
	}
}
