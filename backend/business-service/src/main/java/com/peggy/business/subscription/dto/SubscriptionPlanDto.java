package com.peggy.business.subscription.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SubscriptionPlanDto {
    private String tier;
    private String name;
    private String badgeLabel;
    private BigDecimal monthlyPriceIdr;
    private BigDecimal yearlyPriceIdr;
    private BigDecimal lifetimePriceIdr;
    private Integer pocketLimit;
    private Integer monthlyAiCredits;
    private List<String> highlights;
    private boolean isPopular;
}
