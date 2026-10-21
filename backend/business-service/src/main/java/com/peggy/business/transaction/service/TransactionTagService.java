package com.peggy.business.transaction.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.transaction.entity.TransactionTag;

import java.util.List;

public interface TransactionTagService extends IService<TransactionTag> {

	List<TransactionTag> listByTransactionId(Long transactionId);

	List<TransactionTag> listByTagId(Long tagId);
}
