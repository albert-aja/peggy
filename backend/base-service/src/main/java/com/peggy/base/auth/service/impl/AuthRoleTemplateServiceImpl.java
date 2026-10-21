package com.peggy.base.auth.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import com.peggy.base.auth.mapper.AuthRoleTemplateMapper;
import com.peggy.base.auth.service.AuthRoleTemplateService;
import org.springframework.stereotype.Service;

/**
 * Default implementation of {@link AuthRoleTemplateService}.
 */
@Service
public class AuthRoleTemplateServiceImpl extends ServiceImpl<AuthRoleTemplateMapper, AuthRoleTemplate> implements AuthRoleTemplateService {
}
