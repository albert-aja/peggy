package com.peggy.business.referral.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RedeemReferralRequest implements Serializable {
    private static final long serialVersionUID = 1L;

    @NotBlank(message = "Referral code cannot be blank")
    private String referralCode;

    private String deviceId;
}
