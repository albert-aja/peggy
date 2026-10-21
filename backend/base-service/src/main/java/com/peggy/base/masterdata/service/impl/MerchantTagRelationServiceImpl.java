package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.MerchantTagRelation;
import com.peggy.base.masterdata.mapper.MerchantTagRelationMapper;
import com.peggy.base.masterdata.service.MerchantTagRelationService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class MerchantTagRelationServiceImpl extends ServiceImpl<MerchantTagRelationMapper, MerchantTagRelation> implements MerchantTagRelationService {

	@Override
	public List<MerchantTagRelation> listByMerchantId(Long merchantId) {
		return lambdaQuery().eq(MerchantTagRelation::getMerchantId, merchantId).list();
	}

	@Override
	public List<MerchantTagRelation> listByTagId(Long tagId) {
		return lambdaQuery().eq(MerchantTagRelation::getTagId, tagId).list();
	}
}
