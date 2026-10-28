package com.peggy.base.auth.rpc;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import com.peggy.base.auth.mapper.AuthCapabilityMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateCapabilityMapper;
import com.peggy.base.auth.mapper.AuthRoleTemplateMapper;
import com.peggy.shared.rpc.RoleCapabilityRpcService;
import lombok.RequiredArgsConstructor;
import org.apache.dubbo.config.annotation.DubboService;

import java.util.List;
import java.util.Objects;

@DubboService
@RequiredArgsConstructor
public class RoleCapabilityRpcServiceImpl implements RoleCapabilityRpcService {
	private final AuthRoleTemplateMapper templateMapper;
	private final AuthRoleTemplateCapabilityMapper grantMapper;
	private final AuthCapabilityMapper capabilityMapper;

	@Override
	public List<String> getGrantedCapabilities(Long templateId) {
		if (templateId == null || templateMapper.selectById(templateId) == null) return List.of();
		List<Long> ids = grantMapper.selectList(new LambdaQueryWrapper<AuthRoleTemplateCapability>()
				.eq(AuthRoleTemplateCapability::getRoleTemplateId, templateId)).stream()
				.map(AuthRoleTemplateCapability::getCapabilityId).filter(Objects::nonNull).distinct().toList();
		if (ids.isEmpty()) return List.of();
		return capabilityMapper.selectBatchIds(ids).stream()
				.map(com.peggy.base.auth.entity.AuthCapability::getCode)
				.filter(Objects::nonNull).distinct().toList();
	}
}
