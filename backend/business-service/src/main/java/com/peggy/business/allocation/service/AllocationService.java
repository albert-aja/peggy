package com.peggy.business.allocation.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.allocation.entity.Allocation;

import java.util.List;

public interface AllocationService extends IService<Allocation> {

	List<Allocation> listBySubpocketId(Long subpocketId);
}
