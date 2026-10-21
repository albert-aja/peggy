package com.peggy.business.merchantpreference.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.merchantpreference.entity.MerchantPreference;
import com.peggy.business.merchantpreference.mapper.MerchantPreferenceMapper;
import com.peggy.business.merchantpreference.service.MerchantPreferenceService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class MerchantPreferenceServiceImpl
		extends ServiceImpl<MerchantPreferenceMapper, MerchantPreference>
		implements MerchantPreferenceService {

	@Override
	public List<MerchantPreference> listByUserId(Long userId) {
		return lambdaQuery().eq(MerchantPreference::getUserId, userId).list();
	}

	@Override
	public MerchantPreference findByMerchantNormalized(Long userId, String merchantNormalized) {
		return lambdaQuery()
				.eq(MerchantPreference::getUserId, userId)
				.eq(MerchantPreference::getMerchantNormalized, merchantNormalized)
				.one();
	}
}
