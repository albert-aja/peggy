package com.peggy.business.allocation.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.allocation.entity.Allocation;
import com.peggy.business.allocation.mapper.AllocationMapper;
import com.peggy.business.allocation.service.AllocationService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class AllocationServiceImpl
		extends ServiceImpl<AllocationMapper, Allocation>
		implements AllocationService {

	@Override
	public List<Allocation> listBySubpocketId(Long subpocketId) {
		return lambdaQuery().eq(Allocation::getSubpocketId, subpocketId).list();
	}
}
