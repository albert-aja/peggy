package com.peggy.business.pocket.service;

import com.peggy.shared.rpc.RoleCapabilityRpcService;
import org.apache.dubbo.config.annotation.DubboReference;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
public class LiveRoleCapabilities {
	@DubboReference(check = false, timeout = 3000, retries = 0)
	private RoleCapabilityRpcService roleCapabilityRpcService;

	public List<String> getGrantedCapabilities(Long templateId) {
		return roleCapabilityRpcService.getGrantedCapabilities(templateId);
	}
}
