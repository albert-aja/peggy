package com.peggy.business.transaction.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.transaction.entity.TransactionEntity;
import com.peggy.business.transaction.mapper.TransactionEntityMapper;
import com.peggy.business.transaction.service.TransactionEntityService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class TransactionEntityServiceImpl extends ServiceImpl<TransactionEntityMapper, TransactionEntity> implements TransactionEntityService {

	@Override
	public List<TransactionEntity> listByUserId(Long userId) {
		return lambdaQuery().eq(TransactionEntity::getUserId, userId).list();
	}

	@Override
	public TransactionEntity getByNormalizedName(Long userId, String normalizedName) {
		return lambdaQuery()
				.eq(TransactionEntity::getUserId, userId)
				.eq(TransactionEntity::getNormalizedName, normalizedName)
				.one();
	}
}
