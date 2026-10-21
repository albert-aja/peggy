package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.Country;

public interface CountryService extends IService<Country> {

	Country getByIso2Code(String iso2Code);
}
