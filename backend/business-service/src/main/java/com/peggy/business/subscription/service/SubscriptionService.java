package com.peggy.business.subscription.service;

import com.peggy.business.subscription.dto.PromoCodeRequest;
import com.peggy.business.subscription.dto.SubscriptionPlanDto;
import com.peggy.business.subscription.dto.UpgradeSubscriptionRequest;
import com.peggy.business.subscription.dto.UserSubscriptionDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Service
public class SubscriptionService {

    // Thread-safe in-memory subscription store keyed by userId
    private final Map<Long, UserSubscriptionDto> subscriptionStore = new ConcurrentHashMap<>();

    public List<SubscriptionPlanDto> listPlans() {
        return List.of(
                SubscriptionPlanDto.builder()
                        .tier("FREE")
                        .name("Peggy Free")
                        .badgeLabel("FREE")
                        .monthlyPriceIdr(BigDecimal.ZERO)
                        .yearlyPriceIdr(BigDecimal.ZERO)
                        .lifetimePriceIdr(BigDecimal.ZERO)
                        .pocketLimit(3)
                        .monthlyAiCredits(10)
                        .highlights(List.of(
                                "Up to 3 Personal Pockets",
                                "10 Gemini AI Copilot queries per month",
                                "Standard CSV data export",
                                "Basic Safe-to-Spend calculations"
                        ))
                        .isPopular(false)
                        .build(),
                SubscriptionPlanDto.builder()
                        .tier("PRO")
                        .name("Peggy Pro")
                        .badgeLabel("PRO")
                        .monthlyPriceIdr(new BigDecimal("29000"))
                        .yearlyPriceIdr(new BigDecimal("249000"))
                        .lifetimePriceIdr(new BigDecimal("399000"))
                        .pocketLimit(999)
                        .monthlyAiCredits(500)
                        .highlights(List.of(
                                "Unlimited Pockets & Subpocket Envelopes",
                                "500 monthly Gemini AI Copilot queries & OCR",
                                "Bank-Grade Encrypted PDF & Multi-Sheet Excel Exports",
                                "Credit Bureau Score (300-850) & What-If Simulator",
                                "OLED Midnight True Black & Custom Accent Themes",
                                "Encrypted Cloud Backup & Disaster Recovery"
                        ))
                        .isPopular(true)
                        .build(),
                SubscriptionPlanDto.builder()
                        .tier("ULTIMATE")
                        .name("Peggy Ultimate")
                        .badgeLabel("ULTIMATE")
                        .monthlyPriceIdr(new BigDecimal("59000"))
                        .yearlyPriceIdr(new BigDecimal("499000"))
                        .lifetimePriceIdr(new BigDecimal("599000"))
                        .pocketLimit(999)
                        .monthlyAiCredits(999999)
                        .highlights(List.of(
                                "Everything included in Peggy Pro",
                                "Unlimited Gemini AI Copilot Queries (No Monthly Cap)",
                                "Multi-User Shared Pocket Collaboration (Up to 10 members)",
                                "Unlimited Cloud Backup Vault Snapshots",
                                "Exclusive VIP Aquascape Legendary Creature Skins"
                        ))
                        .isPopular(false)
                        .build()
        );
    }

    public UserSubscriptionDto getUserSubscription(Long userId) {
        return subscriptionStore.computeIfAbsent(userId, id -> {
            LocalDateTime now = LocalDateTime.now();
            LocalDateTime nextMonth = now.plusMonths(1).withDayOfMonth(1).withHour(0).withMinute(0);
            return UserSubscriptionDto.builder()
                    .userId(id)
                    .tier("FREE")
                    .billingPeriod("MONTHLY")
                    .status("ACTIVE")
                    .validUntil(null)
                    .autoRenew(false)
                    .originalPurchaseDate(now)
                    .orderId("FREE-" + System.currentTimeMillis())
                    .platform("Internal")
                    .aiCreditsUsed(0)
                    .aiCreditsMonthlyLimit(10)
                    .aiCreditsResetDate(nextMonth)
                    .isPro(false)
                    .isUltimate(false)
                    .build();
        });
    }

    public UserSubscriptionDto upgradeSubscription(Long userId, UpgradeSubscriptionRequest request) {
        String cleanTier = request.getTier().trim().toUpperCase();
        String cleanPeriod = request.getBillingPeriod().trim().toUpperCase();
        String platform = request.getPlatform() != null ? request.getPlatform() : "Google Play Simulator";

        LocalDateTime now = LocalDateTime.now();
        LocalDateTime validUntil = switch (cleanPeriod) {
            case "MONTHLY" -> now.plusDays(30);
            case "YEARLY" -> now.plusDays(365);
            default -> null; // Lifetime
        };

        int credits = switch (cleanTier) {
            case "ULTIMATE" -> 999999;
            case "PRO" -> 500;
            default -> 10;
        };

        boolean isPro = "PRO".equals(cleanTier) || "ULTIMATE".equals(cleanTier);
        boolean isUltimate = "ULTIMATE".equals(cleanTier);

        LocalDateTime nextMonth = now.plusMonths(1).withDayOfMonth(1).withHour(0).withMinute(0);
        UserSubscriptionDto updated = UserSubscriptionDto.builder()
                .userId(userId)
                .tier(cleanTier)
                .billingPeriod(cleanPeriod)
                .status("ACTIVE")
                .validUntil(validUntil)
                .autoRenew(validUntil != null)
                .originalPurchaseDate(now)
                .orderId("ORD-" + System.currentTimeMillis())
                .platform(platform)
                .aiCreditsUsed(0)
                .aiCreditsMonthlyLimit(credits)
                .aiCreditsResetDate(nextMonth)
                .isPro(isPro)
                .isUltimate(isUltimate)
                .build();

        subscriptionStore.put(userId, updated);
        log.info("User {} upgraded to tier: {}", userId, cleanTier);
        return updated;
    }

    public UserSubscriptionDto cancelAutoRenew(Long userId) {
        UserSubscriptionDto current = getUserSubscription(userId);
        current.setAutoRenew(false);
        subscriptionStore.put(userId, current);
        return current;
    }

    public Map<String, Object> redeemPromoCode(Long userId, PromoCodeRequest request) {
        String code = request.getCode().trim().toUpperCase();
        LocalDateTime now = LocalDateTime.now();

        return switch (code) {
            case "PEGGYPRO2026" -> {
                upgradeSubscription(userId, UpgradeSubscriptionRequest.builder()
                        .tier("PRO")
                        .billingPeriod("MONTHLY")
                        .platform("Promo Code (PEGGYPRO2026)")
                        .build());
                yield Map.of("success", true, "message", "1 Month Peggy Pro unlocked!", "tier", "PRO");
            }
            case "VIPLIFETIME" -> {
                upgradeSubscription(userId, UpgradeSubscriptionRequest.builder()
                        .tier("ULTIMATE")
                        .billingPeriod("LIFETIME")
                        .platform("Promo Code (VIPLIFETIME)")
                        .build());
                yield Map.of("success", true, "message", "VIP Lifetime Access unlocked!", "tier", "ULTIMATE");
            }
            case "AICREDIT100" -> {
                UserSubscriptionDto current = getUserSubscription(userId);
                current.setAiCreditsMonthlyLimit(current.getAiCreditsMonthlyLimit() + 100);
                subscriptionStore.put(userId, current);
                yield Map.of("success", true, "message", "+100 AI credits added!", "tier", current.getTier());
            }
            default -> throw new IllegalArgumentException("Invalid promo code: " + code);
        };
    }

    public Map<String, Object> consumeAiCredit(Long userId, int count) {
        UserSubscriptionDto current = getUserSubscription(userId);
        if (current.getIsUltimate()) {
            return Map.of("allowed", true, "remaining", 999999);
        }
        int remaining = current.getAiCreditsMonthlyLimit() - current.getAiCreditsUsed();
        if (remaining < count) {
            return Map.of("allowed", false, "remaining", Math.max(0, remaining), "message", "Quota exceeded");
        }
        current.setAiCreditsUsed(current.getAiCreditsUsed() + count);
        subscriptionStore.put(userId, current);
        return Map.of("allowed", true, "remaining", current.getAiCreditsMonthlyLimit() - current.getAiCreditsUsed());
    }
}
