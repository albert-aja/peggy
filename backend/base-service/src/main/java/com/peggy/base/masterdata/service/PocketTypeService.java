package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.PocketType;

public interface PocketTypeService extends IService<PocketType> {

	PocketType getByCode(String code);
}
