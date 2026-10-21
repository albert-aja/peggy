package com.peggy.business.splitbill.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.splitbill.entity.SplitBill;

import java.util.List;

/**
 * Service contract for {@code SplitBill}.
 */
public interface SplitBillService extends IService<SplitBill> {

	List<SplitBill> listByOwnerId(Long ownerId);

	SplitBill updateStatus(Long ownerId, Long id, String status);
}
