package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.Merchant;

import java.util.List;

public interface MerchantService extends IService<Merchant> {

	List<Merchant> listByUserId(Long userId);

	Merchant getByNormalizedName(String normalizedName);
}
