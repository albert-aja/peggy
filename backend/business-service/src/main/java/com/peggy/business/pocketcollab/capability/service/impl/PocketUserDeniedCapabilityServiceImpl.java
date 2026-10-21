package com.peggy.business.pocketcollab.capability.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.pocketcollab.capability.entity.PocketUserDeniedCapability;
import com.peggy.business.pocketcollab.capability.mapper.PocketUserDeniedCapabilityMapper;
import com.peggy.business.pocketcollab.capability.service.PocketUserDeniedCapabilityService;
import org.springframework.stereotype.Service;

@Service
public class PocketUserDeniedCapabilityServiceImpl extends ServiceImpl<PocketUserDeniedCapabilityMapper, PocketUserDeniedCapability> implements PocketUserDeniedCapabilityService {}
