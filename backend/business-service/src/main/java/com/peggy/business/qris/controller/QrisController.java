package com.peggy.business.qris.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import com.peggy.shared.dto.BaseResponse;
import lombok.Builder;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.Map;

@RestController
@RequestMapping("/api/qris")
@RequiredArgsConstructor
public class QrisController {

	private final PocketService pocketService;
	private final TransactionService transactionService;

	@PostMapping("/decode")
	public BaseResponse<QrisPayload> decode(@RequestBody Map<String, String> body) {
		String rawQris = body.get("rawQris");
		if (rawQris == null || rawQris.isBlank()) {
			throw new BusinessException("INVALID_QRIS", "QRIS string cannot be empty");
		}
		QrisPayload parsed = parseEmvQris(rawQris);
		return BaseResponse.ok(parsed);
	}

	@PostMapping("/pay")
	@Transactional
	public BaseResponse<Map<String, Object>> pay(
			@RequestHeader("X-User-Id") Long userId,
			@RequestBody QrisPaymentRequest request) {

		if (request.getAmount() == null || request.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
			throw new BusinessException("INVALID_AMOUNT", "Payment amount must be greater than zero");
		}

		Pocket pocket = pocketService.getById(request.getPocketId());
		if (pocket == null || !pocket.getUserId().equals(userId)) {
			throw new BusinessException("POCKET_NOT_FOUND", "Pocket not found or not owned by user");
		}

		BigDecimal bal = pocket.getBalance() != null ? pocket.getBalance() : BigDecimal.ZERO;
		if (bal.compareTo(request.getAmount()) < 0) {
			throw new BusinessException("INSUFFICIENT_FUNDS", "Insufficient balance in selected pocket");
		}

		// Deduct pocket balance
		pocket.setBalance(bal.subtract(request.getAmount()));
		pocketService.updateById(pocket);

		// Record transaction
		Transaction tx = new Transaction();
		tx.setUserId(userId);
		tx.setPocketId(pocket.getId());
		tx.setAmount(request.getAmount());
		tx.setType("expense");
		tx.setSource("qris");
		tx.setStatus("completed");
		tx.setMerchantName(request.getMerchantName());
		tx.setMetadata(String.format("{\"merchantCity\":\"%s\"}", request.getMerchantCity()));
		tx.setTransactionTime(LocalDateTime.now());
		tx.setCompletedAt(LocalDateTime.now());
		transactionService.createTransaction(userId, tx);

		Map<String, Object> response = new HashMap<>();
		response.put("transactionId", tx.getId());
		response.put("merchantName", request.getMerchantName());
		response.put("amountPaid", request.getAmount());
		response.put("newPocketBalance", pocket.getBalance());
		response.put("status", "SUCCESS");

		return BaseResponse.ok(response);
	}

	private QrisPayload parseEmvQris(String raw) {
		String merchantName = "Merchant Indomaret";
		String merchantCity = "Jakarta";
		BigDecimal amount = null;

		int idx = 0;
		while (idx + 4 <= raw.length()) {
			String tag = raw.substring(idx, idx + 2);
			try {
				int len = Integer.parseInt(raw.substring(idx + 2, idx + 4));
				if (idx + 4 + len <= raw.length()) {
					String val = raw.substring(idx + 4, idx + 4 + len);
					if ("59".equals(tag)) merchantName = val;
					if ("60".equals(tag)) merchantCity = val;
					if ("54".equals(tag)) amount = new BigDecimal(val);
				}
				idx += 4 + len;
			} catch (Exception e) {
				break;
			}
		}

		return QrisPayload.builder()
				.merchantName(merchantName)
				.merchantCity(merchantCity)
				.amount(amount)
				.currency("IDR")
				.isValid(true)
				.build();
	}

	@Data
	@Builder
	public static class QrisPayload {
		private String merchantName;
		private String merchantCity;
		private BigDecimal amount;
		private String currency;
		private boolean isValid;
	}

	@Data
	public static class QrisPaymentRequest {
		private Long pocketId;
		private BigDecimal amount;
		private String merchantName;
		private String merchantCity;
	}
}
