package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.MerchantTag;

public interface MerchantTagService extends IService<MerchantTag> {

	MerchantTag getByTag(String tag);
}
