package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Merchant;
import com.peggy.base.masterdata.mapper.MerchantMapper;
import com.peggy.base.masterdata.service.MerchantService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class MerchantServiceImpl extends ServiceImpl<MerchantMapper, Merchant> implements MerchantService {

	@Override
	public List<Merchant> listByUserId(Long userId) {
		return lambdaQuery().eq(Merchant::getUserId, userId).list();
	}

	@Override
	public Merchant getByNormalizedName(String normalizedName) {
		return lambdaQuery().eq(Merchant::getNormalizedName, normalizedName).one();
	}
}
