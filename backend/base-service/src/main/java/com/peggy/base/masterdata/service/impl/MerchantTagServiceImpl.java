package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.MerchantTag;
import com.peggy.base.masterdata.mapper.MerchantTagMapper;
import com.peggy.base.masterdata.service.MerchantTagService;
import org.springframework.stereotype.Service;

@Service
public class MerchantTagServiceImpl extends ServiceImpl<MerchantTagMapper, MerchantTag> implements MerchantTagService {

	@Override
	public MerchantTag getByTag(String tag) {
		return lambdaQuery().eq(MerchantTag::getTag, tag).one();
	}
}
