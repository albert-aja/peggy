package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.Currency;

public interface CurrencyService extends IService<Currency> {

	Currency getByCode(String code);
}
