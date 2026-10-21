package com.peggy.business.merchantpreference.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.merchantpreference.entity.MerchantPreference;

import java.util.List;

public interface MerchantPreferenceService extends IService<MerchantPreference> {

	List<MerchantPreference> listByUserId(Long userId);

	MerchantPreference findByMerchantNormalized(Long userId, String merchantNormalized);
}
