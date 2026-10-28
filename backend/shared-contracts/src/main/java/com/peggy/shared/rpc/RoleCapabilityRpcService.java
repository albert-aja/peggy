package com.peggy.shared.rpc;

import java.util.List;

/** Live grants only: callers must not infer permissions from template names. */
public interface RoleCapabilityRpcService {
	List<String> getGrantedCapabilities(Long templateId);
}
