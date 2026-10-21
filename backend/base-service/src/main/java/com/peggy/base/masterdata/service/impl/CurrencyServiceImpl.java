package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Currency;
import com.peggy.base.masterdata.mapper.CurrencyMapper;
import com.peggy.base.masterdata.service.CurrencyService;
import org.springframework.stereotype.Service;

@Service
public class CurrencyServiceImpl extends ServiceImpl<CurrencyMapper, Currency> implements CurrencyService {

	@Override
	public Currency getByCode(String code) {
		return lambdaQuery().eq(Currency::getCode, code).one();
	}
}
