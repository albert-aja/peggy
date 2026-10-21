package com.peggy.base.masterdata.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.masterdata.entity.Currency;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface CurrencyMapper extends BaseMapper<Currency> {
}
