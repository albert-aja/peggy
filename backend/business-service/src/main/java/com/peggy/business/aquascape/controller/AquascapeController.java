package com.peggy.business.aquascape.controller;

import com.peggy.business.aquascape.entity.AquascapeCreature;
import com.peggy.business.aquascape.entity.AquascapeTank;
import com.peggy.business.aquascape.service.AquascapeService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/aquascape")
@RequiredArgsConstructor
public class AquascapeController {

	private final AquascapeService aquascapeService;

	@GetMapping("/tank")
	public BaseResponse<AquascapeTank> getTank(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(aquascapeService.getOrCreateTank(userId));
	}

	@GetMapping("/creatures")
	public BaseResponse<List<AquascapeCreature>> listCreatures(@RequestHeader("X-User-Id") Long userId) {
		AquascapeTank tank = aquascapeService.getOrCreateTank(userId);
		return BaseResponse.ok(aquascapeService.listCreatures(tank.getId()));
	}

	@PostMapping("/feed")
	public BaseResponse<AquascapeTank> feed(@RequestHeader("X-User-Id") Long userId) {
		return BaseResponse.ok(aquascapeService.feedTank(userId));
	}

	@PostMapping("/creatures")
	public BaseResponse<AquascapeCreature> addCreature(
			@RequestHeader("X-User-Id") Long userId,
			@RequestBody AquascapeCreature creature) {
		AquascapeTank tank = aquascapeService.getOrCreateTank(userId);
		return BaseResponse.ok(aquascapeService.addCreature(tank.getId(), creature));
	}
}
