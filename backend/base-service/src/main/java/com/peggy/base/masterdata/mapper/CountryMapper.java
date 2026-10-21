package com.peggy.base.masterdata.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.masterdata.entity.Country;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface CountryMapper extends BaseMapper<Country> {
}
