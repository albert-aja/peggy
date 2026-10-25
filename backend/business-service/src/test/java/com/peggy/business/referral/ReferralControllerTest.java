package com.peggy.business.referral;

import com.peggy.business.referral.controller.ReferralController;
import com.peggy.business.referral.dto.*;
import com.peggy.business.referral.service.ReferralService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class ReferralControllerTest {

    @Mock
    private ReferralService referralService;

    @InjectMocks
    private ReferralController referralController;

    @BeforeEach
    void setUp() {
        MockitoAnnotations.openMocks(this);
    }

    @Test
    void getSummary_returnsOkResponse() {
        ReferralSummaryDto mockSummary = ReferralSummaryDto.builder()
                .userId(1L)
                .referralCode("PEGGY-HERO1")
                .totalReferrals(3)
                .activeReferrals(2)
                .currentTierName("Starter")
                .nextTierName("Connector")
                .build();

        when(referralService.getSummary(1L)).thenReturn(mockSummary);

        BaseResponse<ReferralSummaryDto> response = referralController.getSummary(1L);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertEquals("PEGGY-HERO1", response.getData().getReferralCode());
        assertEquals("Starter", response.getData().getCurrentTierName());
        verify(referralService, times(1)).getSummary(1L);
    }

    @Test
    void getReferralCode_returnsCodeAndLink() {
        when(referralService.getOrCreateReferralCode(1L)).thenReturn("PEGGY-HERO1");

        BaseResponse<Map<String, String>> response = referralController.getReferralCode(1L);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertEquals("PEGGY-HERO1", response.getData().get("referralCode"));
        assertTrue(response.getData().get("inviteLink").contains("PEGGY-HERO1"));
    }

    @Test
    void redeemReferralCode_returnsSuccessOnValidCode() {
        RedeemReferralRequest request = RedeemReferralRequest.builder()
                .referralCode("PEGGY-HERO1")
                .deviceId("device-xyz")
                .build();

        Map<String, Object> serviceResult = Map.of(
                "success", true,
                "bonusRewardIdr", 10000L,
                "bonusXp", 500
        );

        when(referralService.redeemCode(2L, "PEGGY-HERO1", "device-xyz")).thenReturn(serviceResult);

        BaseResponse<Map<String, Object>> response = referralController.redeemReferralCode(2L, request);

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertEquals(10000L, response.getData().get("bonusRewardIdr"));
    }

    @Test
    void claimTierReward_returnsResult() {
        ClaimRewardResultDto mockResult = ClaimRewardResultDto.builder()
                .success(true)
                .tierId("TIER_2")
                .tierName("Connector")
                .cashBonusIdr(35000L)
                .xpBonus(1500)
                .build();

        when(referralService.claimTierReward(1L, "TIER_2")).thenReturn(mockResult);

        BaseResponse<ClaimRewardResultDto> response = referralController.claimTierReward(1L, "TIER_2");

        assertNotNull(response);
        assertTrue(response.isSuccess());
        assertEquals("Connector", response.getData().getTierName());
        assertEquals(35000L, response.getData().getCashBonusIdr());
    }
}
