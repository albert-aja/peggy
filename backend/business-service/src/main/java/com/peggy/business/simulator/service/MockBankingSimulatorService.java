package com.peggy.business.simulator.service;

import com.peggy.business.simulator.model.BankWebhookEmitRequest;
import com.peggy.business.simulator.model.QrisGenerateRequest;
import com.peggy.business.simulator.model.QrisGenerateResponse;
import com.peggy.business.simulator.model.SimulatedBankEvent;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.text.DecimalFormat;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.ConcurrentLinkedDeque;

@Service
public class MockBankingSimulatorService {

	private static final int MAX_HISTORY_CAPACITY = 100;
	private final Deque<SimulatedBankEvent> eventHistory = new ConcurrentLinkedDeque<>();

	/**
	 * Emit simulated bank webhook and push notification
	 */
	public SimulatedBankEvent emitBankWebhook(BankWebhookEmitRequest request) {
		long start = System.currentTimeMillis();

		String eventId = "SIM-EVT-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
		String refNo = request.getReferenceNumber() != null && !request.getReferenceNumber().isBlank()
				? request.getReferenceNumber()
				: request.getBankCode() + "-" + System.currentTimeMillis() % 1000000;

		String formattedNotification = formatPushNotification(
				request.getBankCode(),
				request.getTransactionType(),
				request.getAmount() != null ? request.getAmount() : BigDecimal.ZERO,
				request.getMerchantOrParty(),
				request.getAccountNumber(),
				refNo
		);

		Map<String, Object> payload = new LinkedHashMap<>();
		payload.put("eventId", eventId);
		payload.put("bank", request.getBankCode());
		payload.put("accountNumber", request.getAccountNumber());
		payload.put("transactionType", request.getTransactionType());
		payload.put("amount", request.getAmount());
		payload.put("currency", "IDR");
		payload.put("merchantOrParty", request.getMerchantOrParty());
		payload.put("referenceNumber", refNo);
		payload.put("channel", request.getChannel() != null ? request.getChannel() : "PUSH_NOTIFICATION");
		payload.put("notificationText", formattedNotification);
		payload.put("emittedAt", LocalDateTime.now().toString());

		long latency = System.currentTimeMillis() - start + 8; // simulated network roundtrip (8-15ms)

		SimulatedBankEvent event = SimulatedBankEvent.builder()
				.id(eventId)
				.eventType(request.getTransactionType() != null ? request.getTransactionType() : "WEBHOOK_PUSH")
				.bankCode(request.getBankCode())
				.accountNumber(request.getAccountNumber())
				.amount(request.getAmount())
				.merchantOrParty(request.getMerchantOrParty())
				.referenceNumber(refNo)
				.formattedNotification(formattedNotification)
				.status("DELIVERED")
				.responseCode(200)
				.latencyMs(latency)
				.payload(payload)
				.timestamp(LocalDateTime.now())
				.build();

		addEventToHistory(event);
		return event;
	}

	/**
	 * Generate an authoritative EMVCo ASPI QRIS payload with TLV tagging and CRC16-CCITT checksum
	 */
	public QrisGenerateResponse generateQris(QrisGenerateRequest req) {
		String merchantName = req.getMerchantName() != null && !req.getMerchantName().isBlank()
				? req.getMerchantName()
				: "Peggy Sandbox Merchant";
		String merchantCity = req.getMerchantCity() != null && !req.getMerchantCity().isBlank()
				? req.getMerchantCity().toUpperCase()
				: "JAKARTA";
		String acquirer = req.getAcquirerCode() != null && !req.getAcquirerCode().isBlank()
				? req.getAcquirerCode()
				: "BCA";
		String nmid = req.getNmid() != null && !req.getNmid().isBlank()
				? req.getNmid()
				: "ID1020039201940";
		String postalCode = req.getPostalCode() != null && !req.getPostalCode().isBlank()
				? req.getPostalCode()
				: "10310";
		boolean isDynamic = Boolean.TRUE.equals(req.getDynamic());
		String poi = isDynamic ? "12" : "11";

		Map<String, String> tlvMap = new LinkedHashMap<>();

		// 00: Payload Format Indicator (01)
		tlvMap.put("00", "01");
		// 01: Point of Initiation Method (11: Static, 12: Dynamic)
		tlvMap.put("01", poi);

		// 26 / 51: Merchant Account Information (Acquirer reverse domain & NMID)
		String maiPayload = buildTlv("00", "COM.PEGGY.PAY") + buildTlv("01", nmid);
		tlvMap.put("26", maiPayload);

		// 52: Merchant Category Code (5812: Eating places / general retail)
		tlvMap.put("52", "5812");
		// 53: Transaction Currency (360 = IDR)
		tlvMap.put("53", "360");

		// 54: Transaction Amount (Mandatory for Dynamic QR)
		if (req.getAmount() != null && req.getAmount().compareTo(BigDecimal.ZERO) > 0) {
			tlvMap.put("54", req.getAmount().setScale(2, java.math.RoundingMode.HALF_UP).toPlainString());
		}

		// 58: Country Code (ID)
		tlvMap.put("58", "ID");
		// 59: Merchant Name
		tlvMap.put("59", merchantName);
		// 60: Merchant City
		tlvMap.put("60", merchantCity);
		// 61: Postal Code
		tlvMap.put("61", postalCode);

		// 62: Additional Data Field (Invoice / Reference label)
		if (req.getBillNumber() != null && !req.getBillNumber().isBlank()) {
			tlvMap.put("62", buildTlv("01", req.getBillNumber()));
		}

		// Assemble body before Tag 63
		StringBuilder rawBuilder = new StringBuilder();
		for (Map.Entry<String, String> entry : tlvMap.entrySet()) {
			rawBuilder.append(buildTlv(entry.getKey(), entry.getValue()));
		}

		// Tag 63: CRC16 Checksum
		rawBuilder.append("6304");
		String crc = calculateCrc16(rawBuilder.toString());
		rawBuilder.append(crc);
		tlvMap.put("63", crc);

		String fullQris = rawBuilder.toString();

		return QrisGenerateResponse.builder()
				.rawQris(fullQris)
				.merchantName(merchantName)
				.merchantCity(merchantCity)
				.acquirerCode(acquirer)
				.nmid(nmid)
				.amount(req.getAmount())
				.isDynamic(isDynamic)
				.pointOfInitiation(poi)
				.crc16(crc)
				.tlvTags(tlvMap)
				.build();
	}

	/**
	 * Simulate incoming QRIS payment event and add to audit log
	 */
	public SimulatedBankEvent simulateQrisPayment(QrisGenerateRequest req) {
		QrisGenerateResponse generated = generateQris(req);
		BigDecimal amount = req.getAmount() != null ? req.getAmount() : new BigDecimal("45000.00");

		BankWebhookEmitRequest emitReq = BankWebhookEmitRequest.builder()
				.bankCode(req.getAcquirerCode() != null ? req.getAcquirerCode() : "BCA")
				.accountNumber("9876543210")
				.transactionType("QRIS_PAYMENT")
				.amount(amount)
				.merchantOrParty(generated.getMerchantName() + " (" + generated.getMerchantCity() + ")")
				.referenceNumber("QRIS-" + System.currentTimeMillis() % 1000000)
				.channel("QRIS_SCAN")
				.build();

		SimulatedBankEvent event = emitBankWebhook(emitReq);
		event.getPayload().put("rawQris", generated.getRawQris());
		event.getPayload().put("nmid", generated.getNmid());
		return event;
	}

	/**
	 * Retrieve simulated event history
	 */
	public List<SimulatedBankEvent> getEventHistory(String bankCode) {
		List<SimulatedBankEvent> list = new ArrayList<>(eventHistory);
		if (bankCode != null && !bankCode.isBlank() && !"ALL".equalsIgnoreCase(bankCode)) {
			list.removeIf(e -> !bankCode.equalsIgnoreCase(e.getBankCode()));
		}
		return list;
	}

	/**
	 * Clear event history
	 */
	public void clearHistory() {
		eventHistory.clear();
	}

	/**
	 * Return sandbox realistic preset templates
	 */
	public List<Map<String, Object>> getSimulatorTemplates() {
		List<Map<String, Object>> templates = new ArrayList<>();

		templates.add(createTemplate(
				"Starbucks Coffee QRIS Payment",
				"QRIS_PAYMENT",
				"BCA",
				new BigDecimal("58000.00"),
				"Starbucks Reserve Senopati",
				"1234567890",
				"m-BCA: Pembayaran QRIS Rp 58.000,00 ke STARBUCKS RSVR berhasil. Reff: 981240"
		));

		templates.add(createTemplate(
				"BCA Inbound Salary Payroll Transfer",
				"TRANSFER_IN",
				"BCA",
				new BigDecimal("18500000.00"),
				"PT TEKNOLOGI KARYA UTAMA",
				"8820194821",
				"m-BCA: TRSF E-BANKING CR Rp 18.500.000,00 DARI PT TEKNOLOGI KARYA UTAMA KE REK 8820194821"
		));

		templates.add(createTemplate(
				"Mandiri Livin' Restaurant Dining QRIS",
				"QRIS_PAYMENT",
				"MANDIRI",
				new BigDecimal("385000.00"),
				"Sushi Tei Plaza Indonesia",
				"14000192837",
				"Livin': Transaksi QRIS Rp 385.000 di SUSHI TEI PLAZA INDONESIA sukses. Sisa saldo Rp 4.250.000"
		));

		templates.add(createTemplate(
				"GoPay Auto-Debit Subscription",
				"BILL_PAYMENT",
				"GOPAY",
				new BigDecimal("54990.00"),
				"Spotify Premium Individual",
				"08129840192",
				"GoPay: Pembayaran otomatis ke SPOTIFY sebesar Rp54.990 telah berhasil dipotong dari saldo GoPay Anda."
		));

		templates.add(createTemplate(
				"High-Value Outbound Transfer (Step-Up Auth Trigger)",
				"TRANSFER_OUT",
				"BCA",
				new BigDecimal("12500000.00"),
				"INVESTASI REKSA DANA BIBIT",
				"1234567890",
				"m-BCA: Transfer keluar Rp 12.500.000,00 ke BIBIT TUMBUH BERSAMA. Memerlukan verifikasi otentikasi biometrik."
		));

		templates.add(createTemplate(
				"Indomaret Convenience Store Dynamic QRIS",
				"QRIS_PAYMENT",
				"MANDIRI",
				new BigDecimal("47500.00"),
				"Indomaret Kemang Raya",
				"14000192837",
				"Livin': Pembayaran QRIS Rp 47.500 di INDOMARET KEMANG sukses."
		));

		return templates;
	}

	private Map<String, Object> createTemplate(
			String title,
			String type,
			String bank,
			BigDecimal amount,
			String merchant,
			String account,
			String notification) {
		Map<String, Object> t = new LinkedHashMap<>();
		t.put("title", title);
		t.put("type", type);
		t.put("bank", bank);
		t.put("bankCode", bank);
		t.put("amount", amount);
		t.put("merchant", merchant);
		t.put("account", account);
		t.put("sampleNotification", notification);
		return t;
	}

	private String buildTlv(String tag, String value) {
		byte[] bytes = value.getBytes(StandardCharsets.UTF_8);
		return tag + String.format("%02d", bytes.length) + value;
	}

	/**
	 * Standard EMVCo QR CRC16-CCITT calculation
	 */
	public static String calculateCrc16(String str) {
		int crc = 0xFFFF;
		int polynomial = 0x1021;
		byte[] bytes = str.getBytes(StandardCharsets.UTF_8);
		for (byte b : bytes) {
			for (int i = 0; i < 8; i++) {
				boolean bit = ((b >> (7 - i)) & 1) == 1;
				boolean c15 = ((crc >> 15) & 1) == 1;
				crc <<= 1;
				if (c15 ^ bit) crc ^= polynomial;
			}
		}
		crc &= 0xFFFF;
		return String.format("%04X", crc);
	}

	private String formatPushNotification(
			String bankCode,
			String type,
			BigDecimal amount,
			String merchantOrParty,
			String account,
			String refNo) {
		DecimalFormat idrFormat = new DecimalFormat("#,###");
		String amtStr = "Rp " + idrFormat.format(amount);
		String dateStr = LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM HH:mm"));

		switch (bankCode.toUpperCase()) {
			case "BCA":
				if ("TRANSFER_IN".equalsIgnoreCase(type)) {
					return String.format("m-BCA: %s TRSF E-BANKING CR %s DARI %s KE REK %s",
							dateStr, amtStr, merchantOrParty, account);
				} else if ("QRIS_PAYMENT".equalsIgnoreCase(type)) {
					return String.format("m-BCA: Pembayaran QRIS %s ke %s berhasil. Reff: %s",
							amtStr, merchantOrParty, refNo);
				} else {
					return String.format("m-BCA: %s TRSF E-BANKING DB %s KE %s",
							dateStr, amtStr, merchantOrParty);
				}
			case "MANDIRI":
				if ("QRIS_PAYMENT".equalsIgnoreCase(type)) {
					return String.format("Livin': Transaksi QRIS %s di %s sukses. No Ref: %s",
							amtStr, merchantOrParty, refNo);
				} else {
					return String.format("Livin': Transfer %s ke %s sukses. Tanggal: %s",
							amtStr, merchantOrParty, dateStr);
				}
			case "BRI":
				return String.format("BRImo: Transaksi %s sebesar %s ke %s berhasil diproses pada %s. Reff: %s",
						type, amtStr, merchantOrParty, dateStr, refNo);
			case "GOPAY":
				return String.format("GoPay: Pembayaran %s ke %s berhasil. Terima kasih telah menggunakan GoPay!",
						amtStr, merchantOrParty);
			case "OVO":
				return String.format("OVO: Pembayaran sebesar %s ke %s sukses pada %s.",
						amtStr, merchantOrParty, dateStr);
			case "DANA":
				return String.format("DANA: Transaksi %s senilai %s di %s berhasil dibayar.",
						type, amtStr, merchantOrParty);
			default:
				return String.format("%s: Transaksi %s senilai %s berhasil ke %s. Ref: %s",
						bankCode, type, amtStr, merchantOrParty, refNo);
		}
	}

	private void addEventToHistory(SimulatedBankEvent event) {
		eventHistory.addFirst(event);
		while (eventHistory.size() > MAX_HISTORY_CAPACITY) {
			eventHistory.removeLast();
		}
	}
}
