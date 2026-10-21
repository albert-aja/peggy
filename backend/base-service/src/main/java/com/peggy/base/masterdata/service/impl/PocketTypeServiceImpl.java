package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.PocketType;
import com.peggy.base.masterdata.mapper.PocketTypeMapper;
import com.peggy.base.masterdata.service.PocketTypeService;
import org.springframework.stereotype.Service;

@Service
public class PocketTypeServiceImpl extends ServiceImpl<PocketTypeMapper, PocketType> implements PocketTypeService {

	@Override
	public PocketType getByCode(String code) {
		return lambdaQuery().eq(PocketType::getCode, code).one();
	}
}
