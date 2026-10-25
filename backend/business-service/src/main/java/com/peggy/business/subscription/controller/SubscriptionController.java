package com.peggy.business.subscription.controller;

import com.peggy.business.subscription.dto.PromoCodeRequest;
import com.peggy.business.subscription.dto.SubscriptionPlanDto;
import com.peggy.business.subscription.dto.UpgradeSubscriptionRequest;
import com.peggy.business.subscription.dto.UserSubscriptionDto;
import com.peggy.business.subscription.service.SubscriptionService;
import com.peggy.shared.dto.BaseResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/subscriptions")
@RequiredArgsConstructor
public class SubscriptionController {

    private final SubscriptionService subscriptionService;

    @GetMapping("/me")
    public BaseResponse<UserSubscriptionDto> getMySubscription(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
        return BaseResponse.ok(subscriptionService.getUserSubscription(userId));
    }

    @GetMapping("/plans")
    public BaseResponse<List<SubscriptionPlanDto>> listPlans() {
        return BaseResponse.ok(subscriptionService.listPlans());
    }

    @PostMapping("/upgrade")
    public BaseResponse<UserSubscriptionDto> upgrade(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @Valid @RequestBody UpgradeSubscriptionRequest request) {
        return BaseResponse.ok(subscriptionService.upgradeSubscription(userId, request));
    }

    @PostMapping("/cancel")
    public BaseResponse<UserSubscriptionDto> cancelAutoRenew(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId) {
        return BaseResponse.ok(subscriptionService.cancelAutoRenew(userId));
    }

    @PostMapping("/promo")
    public BaseResponse<Map<String, Object>> redeemPromoCode(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @Valid @RequestBody PromoCodeRequest request) {
        try {
            return BaseResponse.ok(subscriptionService.redeemPromoCode(userId, request));
        } catch (IllegalArgumentException e) {
            return BaseResponse.error(e.getMessage());
        }
    }

    @PostMapping("/ai-credit/consume")
    public BaseResponse<Map<String, Object>> consumeAiCredit(
            @RequestHeader(value = "X-User-Id", defaultValue = "1") Long userId,
            @RequestParam(defaultValue = "1") int count) {
        return BaseResponse.ok(subscriptionService.consumeAiCredit(userId, count));
    }
}
