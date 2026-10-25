package com.peggy.business.referral.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class ReferralRecordDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private String id;
    private Long referrerUserId;
    private Long refereeUserId;
    private String refereeName;
    private String maskedContact;
    private String referralCode;
    /**
     * PENDING, ACTIVE, COMPLETED
     */
    private String status;
    private long rewardEarnedIdr;
    private int xpEarned;
    private Long joinedAt;
    private Long completedAt;
}
