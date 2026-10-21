package com.peggy.business.pocketcollab.approval.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.pocketcollab.approval.entity.PocketApproval;
import com.peggy.business.pocketcollab.approval.mapper.PocketApprovalMapper;
import com.peggy.business.pocketcollab.approval.service.PocketApprovalService;
import org.springframework.stereotype.Service;

@Service
public class PocketApprovalServiceImpl extends ServiceImpl<PocketApprovalMapper, PocketApproval> implements PocketApprovalService {}
