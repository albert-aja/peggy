package com.peggy.business.subscription.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UserSubscriptionDto {
    private Long userId;
    private String tier;
    private String billingPeriod;
    private String status;
    private LocalDateTime validUntil;
    private Boolean autoRenew;
    private LocalDateTime originalPurchaseDate;
    private String orderId;
    private String platform;
    private Integer aiCreditsUsed;
    private Integer aiCreditsMonthlyLimit;
    private LocalDateTime aiCreditsResetDate;
    private Boolean isPro;
    private Boolean isUltimate;
}
