package com.peggy.business.referral.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ClaimRewardResultDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private boolean success;
    private String tierId;
    private String tierName;
    private long cashBonusIdr;
    private int xpBonus;
    private String message;
    private Long claimedAt;
}
