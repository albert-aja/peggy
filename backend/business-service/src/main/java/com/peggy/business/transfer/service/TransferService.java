package com.peggy.business.transfer.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.transfer.entity.Transfer;

import java.util.List;

/**
 * Service contract for {@code Transfer}.
 */
public interface TransferService extends IService<Transfer> {

	List<Transfer> listByUserId(Long userId);

	Transfer executeTransfer(Long userId, Transfer transfer);
}
