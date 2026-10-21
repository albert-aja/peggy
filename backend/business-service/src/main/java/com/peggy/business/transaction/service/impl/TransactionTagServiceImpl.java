package com.peggy.business.transaction.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.transaction.entity.TransactionTag;
import com.peggy.business.transaction.mapper.TransactionTagMapper;
import com.peggy.business.transaction.service.TransactionTagService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class TransactionTagServiceImpl extends ServiceImpl<TransactionTagMapper, TransactionTag> implements TransactionTagService {

	@Override
	public List<TransactionTag> listByTransactionId(Long transactionId) {
		return lambdaQuery().eq(TransactionTag::getTransactionId, transactionId).list();
	}

	@Override
	public List<TransactionTag> listByTagId(Long tagId) {
		return lambdaQuery().eq(TransactionTag::getTagId, tagId).list();
	}
}
