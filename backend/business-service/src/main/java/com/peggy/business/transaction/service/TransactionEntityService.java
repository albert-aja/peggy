package com.peggy.business.transaction.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.transaction.entity.TransactionEntity;

import java.util.List;

public interface TransactionEntityService extends IService<TransactionEntity> {

	List<TransactionEntity> listByUserId(Long userId);

	TransactionEntity getByNormalizedName(Long userId, String normalizedName);
}
