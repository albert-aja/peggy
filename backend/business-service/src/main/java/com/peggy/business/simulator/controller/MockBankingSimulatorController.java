package com.peggy.business.simulator.controller;

import com.peggy.business.simulator.model.BankWebhookEmitRequest;
import com.peggy.business.simulator.model.QrisGenerateRequest;
import com.peggy.business.simulator.model.QrisGenerateResponse;
import com.peggy.business.simulator.model.SimulatedBankEvent;
import com.peggy.business.simulator.service.MockBankingSimulatorService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/simulator/bank")
@RequiredArgsConstructor
public class MockBankingSimulatorController {

	private final MockBankingSimulatorService simulatorService;

	@PostMapping("/webhook/emit")
	public BaseResponse<SimulatedBankEvent> emitWebhook(@RequestBody BankWebhookEmitRequest request) {
		SimulatedBankEvent event = simulatorService.emitBankWebhook(request);
		return BaseResponse.ok(event);
	}

	@PostMapping("/qris/generate")
	public BaseResponse<QrisGenerateResponse> generateQris(@RequestBody QrisGenerateRequest request) {
		QrisGenerateResponse response = simulatorService.generateQris(request);
		return BaseResponse.ok(response);
	}

	@PostMapping("/qris/simulate-payment")
	public BaseResponse<SimulatedBankEvent> simulateQrisPayment(@RequestBody QrisGenerateRequest request) {
		SimulatedBankEvent event = simulatorService.simulateQrisPayment(request);
		return BaseResponse.ok(event);
	}

	@GetMapping("/history")
	public BaseResponse<List<SimulatedBankEvent>> getHistory(
			@RequestParam(value = "bankCode", required = false) String bankCode) {
		List<SimulatedBankEvent> history = simulatorService.getEventHistory(bankCode);
		return BaseResponse.ok(history);
	}

	@DeleteMapping("/history")
	public BaseResponse<Map<String, String>> clearHistory() {
		simulatorService.clearHistory();
		return BaseResponse.ok(Map.of("message", "Simulator event history cleared successfully"));
	}

	@GetMapping("/templates")
	public BaseResponse<List<Map<String, Object>>> getTemplates() {
		List<Map<String, Object>> templates = simulatorService.getSimulatorTemplates();
		return BaseResponse.ok(templates);
	}
}
