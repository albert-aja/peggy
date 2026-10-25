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
public class ReferralSummaryDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private Long userId;
    private String referralCode;
    private String inviteLink;
    private String shareMessage;

    // Statistics
    private int totalReferrals;
    private int activeReferrals;
    private int pendingReferrals;
    private long totalEarnedRewardIdr;
    private long claimableRewardIdr;
    private int totalXpEarned;

    // Progression
    private String currentTierName;
    private String nextTierName;
    private int nextTierTarget;
    private int referralsRemainingForNextTier;
    private double progressPercentage;

    // Tiers and history
    private List<ReferralTierDto> tiers;
    private List<ReferralRecordDto> recentReferrals;

    // Redemption status of current user
    private boolean hasRedeemedCode;
    private String redeemedCode;
    private Long redeemedAt;
}
