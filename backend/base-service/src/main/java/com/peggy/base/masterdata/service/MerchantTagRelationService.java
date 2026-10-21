package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.MerchantTagRelation;

import java.util.List;

public interface MerchantTagRelationService extends IService<MerchantTagRelation> {

	List<MerchantTagRelation> listByMerchantId(Long merchantId);

	List<MerchantTagRelation> listByTagId(Long tagId);
}
