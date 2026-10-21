package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Country;
import com.peggy.base.masterdata.mapper.CountryMapper;
import com.peggy.base.masterdata.service.CountryService;
import org.springframework.stereotype.Service;

@Service
public class CountryServiceImpl extends ServiceImpl<CountryMapper, Country> implements CountryService {

	@Override
	public Country getByIso2Code(String iso2Code) {
		return lambdaQuery().eq(Country::getIso2Code, iso2Code).one();
	}
}
