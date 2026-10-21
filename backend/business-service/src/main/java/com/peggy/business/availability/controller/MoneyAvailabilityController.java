package com.peggy.business.availability.controller;

import com.peggy.business.availability.dto.AffordabilityCheckRequestDTO;
import com.peggy.business.availability.dto.AffordabilityCheckResponseDTO;
import com.peggy.business.availability.dto.MoneyAvailabilityDTO;
import com.peggy.business.availability.service.MoneyAvailabilityService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * REST controller for Money Availability Engine ("Safe-to-Spend"),
 * exposing real-time liquidity calculations, deduction breakdown,
 * and purchase affordability testing.
 */
@RestController
@RequestMapping("/api/availability")
@RequiredArgsConstructor
public class MoneyAvailabilityController {

	private final MoneyAvailabilityService availabilityService;

	@GetMapping("/summary")
	public BaseResponse<MoneyAvailabilityDTO> getSummary(
			@RequestHeader("X-User-Id") Long userId,
			@RequestParam(required = false, defaultValue = "30") Integer horizonDays) {
		MoneyAvailabilityDTO dto = availabilityService.calculateAvailability(userId, horizonDays);
		return BaseResponse.ok(dto);
	}

	@PostMapping("/affordability-check")
	public BaseResponse<AffordabilityCheckResponseDTO> checkAffordability(
			@RequestHeader("X-User-Id") Long userId,
			@Valid @RequestBody AffordabilityCheckRequestDTO request) {
		AffordabilityCheckResponseDTO response = availabilityService.checkAffordability(userId, request);
		return BaseResponse.ok(response);
	}
}
