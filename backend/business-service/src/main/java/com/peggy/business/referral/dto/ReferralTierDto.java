package com.peggy.business.referral.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class ReferralTierDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private String tierId;            // e.g. "TIER_1", "TIER_2"
    private String name;              // e.g. "Starter", "Connector", "Ambassador", "Legend"
    private int requiredReferrals;    // 1, 3, 5, 10
    private long cashBonusIdr;        // e.g. 10000, 35000, 75000, 200000
    private int xpBonus;              // 500, 1500, 3000, 10000
    private String perkDescription;   // "Starter Bonus + First Invite Badge"
    private String badgeIcon;         // "gift", "users", "crown", "sparkles"
    private boolean unlocked;
    private boolean claimed;
    private Long claimedAt;
}
