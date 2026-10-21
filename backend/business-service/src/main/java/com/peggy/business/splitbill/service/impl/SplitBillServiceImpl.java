package com.peggy.business.splitbill.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.splitbill.entity.SplitBill;
import com.peggy.business.splitbill.mapper.SplitBillMapper;
import com.peggy.business.splitbill.service.SplitBillService;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Default implementation of {@link SplitBillService}.
 */
@Service
public class SplitBillServiceImpl extends ServiceImpl<SplitBillMapper, SplitBill> implements SplitBillService {

	@Override
	public List<SplitBill> listByOwnerId(Long ownerId) {
		return lambdaQuery().eq(SplitBill::getOwnerId, ownerId).list();
	}

	@Override
	public SplitBill updateStatus(Long ownerId, Long id, String status) {
		SplitBill entity = getById(id);
		if (entity == null || !entity.getOwnerId().equals(ownerId)) {
			throw new BusinessException("SPLIT_BILL_NOT_FOUND", "Split bill not found: " + id);
		}
		entity.setStatus(status);
		updateById(entity);
		return entity;
	}
}
