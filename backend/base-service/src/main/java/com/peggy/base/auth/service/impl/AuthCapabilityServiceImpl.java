package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.auth.entity.AuthCapability;
import com.peggy.base.auth.mapper.AuthCapabilityMapper;
import com.peggy.base.auth.service.AuthCapabilityService;
import org.springframework.stereotype.Service;

/**
 * Default implementation of {@link AuthCapabilityService}.
 */
@Service
public class AuthCapabilityServiceImpl extends ServiceImpl<AuthCapabilityMapper, AuthCapability> implements AuthCapabilityService {
}
