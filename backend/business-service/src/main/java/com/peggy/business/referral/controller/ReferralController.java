package com.peggy.business.referral.controller;

import com.peggy.business.referral.dto.*;
import com.peggy.business.referral.service.ReferralService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/referrals")
@RequiredArgsConstructor
public class ReferralController {

    private final ReferralService referralService;

    @GetMapping("/summary")
    public BaseResponse<ReferralSummaryDto> getSummary(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
        return BaseResponse.ok(referralService.getSummary(userId));
    }

    @GetMapping("/code")
    public BaseResponse<Map<String, String>> getReferralCode(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
        String code = referralService.getOrCreateReferralCode(userId);
        return BaseResponse.ok(Map.of(
                "referralCode", code,
                "inviteLink", "https://peggy.app/join?ref=" + code
        ));
    }

    @GetMapping("/tiers")
    public BaseResponse<List<ReferralTierDto>> listTiers(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
        ReferralSummaryDto summary = referralService.getSummary(userId);
        return BaseResponse.ok(summary.getTiers());
    }

    @PostMapping("/redeem")
    public BaseResponse<Map<String, Object>> redeemReferralCode(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @Valid @RequestBody RedeemReferralRequest request) {
        try {
            Map<String, Object> result = referralService.redeemCode(userId, request.getReferralCode(), request.getDeviceId());
            return BaseResponse.ok(result);
        } catch (IllegalArgumentException | IllegalStateException e) {
            return BaseResponse.error(e.getMessage());
        }
    }

    @PostMapping("/claim/{tierId}")
    public BaseResponse<ClaimRewardResultDto> claimTierReward(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @PathVariable String tierId) {
        try {
            ClaimRewardResultDto result = referralService.claimTierReward(userId, tierId);
            return BaseResponse.ok(result);
        } catch (IllegalArgumentException | IllegalStateException e) {
            return BaseResponse.error(e.getMessage());
        }
    }
}
