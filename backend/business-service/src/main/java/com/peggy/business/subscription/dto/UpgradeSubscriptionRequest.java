package com.peggy.business.subscription.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UpgradeSubscriptionRequest {

    @NotBlank(message = "Tier is required (PRO, ULTIMATE, FREE)")
    private String tier;

    @NotBlank(message = "Billing period is required (MONTHLY, YEARLY, LIFETIME)")
    private String billingPeriod;

    private String platform;
}
