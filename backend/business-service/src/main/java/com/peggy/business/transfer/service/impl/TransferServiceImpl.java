package com.peggy.business.transfer.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transfer.entity.Transfer;
import com.peggy.business.transfer.mapper.TransferMapper;
import com.peggy.business.transfer.service.TransferService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import com.peggy.business.historicalbalance.service.BalanceSnapshotService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Default implementation of {@link TransferService}.
 */
@Service
public class TransferServiceImpl extends ServiceImpl<TransferMapper, Transfer> implements TransferService {

	private final PocketService pocketService;
	private BalanceSnapshotService balanceSnapshotService;

	public TransferServiceImpl(PocketService pocketService) {
		this.pocketService = pocketService;
	}

	@Autowired
	public TransferServiceImpl(
			PocketService pocketService,
			@Autowired(required = false) @Lazy BalanceSnapshotService balanceSnapshotService) {
		this.pocketService = pocketService;
		this.balanceSnapshotService = balanceSnapshotService;
	}

	@Override
	public List<Transfer> listByUserId(Long userId) {
		return lambdaQuery().eq(Transfer::getUserId, userId).list();
	}

	@Override
	@Transactional(rollbackFor = Exception.class)
	public Transfer executeTransfer(Long userId, Transfer transfer) {
		if (transfer.getFromPocketId() == null || transfer.getToPocketId() == null) {
			throw new BusinessException("INVALID_TRANSFER", "Both fromPocketId and toPocketId are required");
		}
		if (transfer.getFromPocketId().equals(transfer.getToPocketId())) {
			throw new BusinessException("INVALID_TRANSFER", "Source and destination pockets cannot be the same");
		}
		if (transfer.getAmount() == null || transfer.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
			throw new BusinessException("INVALID_AMOUNT", "Transfer amount must be greater than 0");
		}

		Pocket fromPocket = pocketService.getById(transfer.getFromPocketId());
		if (fromPocket == null || !fromPocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Source pocket not found or not owned: " + transfer.getFromPocketId());
		}

		Pocket toPocket = pocketService.getById(transfer.getToPocketId());
		if (toPocket == null || !toPocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Destination pocket not found or not owned: " + transfer.getToPocketId());
		}

		BigDecimal fromBalance = fromPocket.getBalance() != null ? fromPocket.getBalance() : BigDecimal.ZERO;
		boolean isLiability = "liability".equalsIgnoreCase(fromPocket.getType());
		if (!isLiability && fromBalance.compareTo(transfer.getAmount()) < 0) {
			throw new BusinessException("INSUFFICIENT_FUNDS", "Insufficient balance in source pocket: " + fromPocket.getName());
		}

		// Atomically debit source and credit destination
		pocketService.adjustBalance(fromPocket.getId(), transfer.getAmount().negate());
		pocketService.adjustBalance(toPocket.getId(), transfer.getAmount());

		transfer.setId(null);
		transfer.setUserId(userId);
		save(transfer);

		if (balanceSnapshotService != null) {
			LocalDate today = LocalDate.now();
			balanceSnapshotService.invalidateSnapshots(fromPocket.getId(), today);
			balanceSnapshotService.invalidateSnapshots(toPocket.getId(), today);
			try {
				balanceSnapshotService.triggerRebuild(userId, fromPocket.getId(), today, today);
				balanceSnapshotService.triggerRebuild(userId, toPocket.getId(), today, today);
			} catch (Exception e) {
				// Non-blocking snapshot rebuild trigger
			}
		}

		return transfer;
	}
}
