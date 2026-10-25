package com.peggy.business.referral;

import com.peggy.business.referral.dto.ClaimRewardResultDto;
import com.peggy.business.referral.dto.ReferralSummaryDto;
import com.peggy.business.referral.dto.ReferralTierDto;
import com.peggy.business.referral.service.ReferralService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class ReferralServiceTest {

    private ReferralService referralService;

    @BeforeEach
    void setUp() {
        referralService = new ReferralService();
    }

    @Test
    void getSummary_returnsValidCodeAndTiers() {
        ReferralSummaryDto summary = referralService.getSummary(1L);

        assertNotNull(summary);
        assertEquals(1L, summary.getUserId());
        assertNotNull(summary.getReferralCode());
        assertTrue(summary.getReferralCode().startsWith("PEGGY-"));
        assertTrue(summary.getInviteLink().contains(summary.getReferralCode()));
        assertEquals(4, summary.getTiers().size());
        assertEquals(2, summary.getActiveReferrals());
        assertEquals("Connector", summary.getNextTierName());
        assertEquals(3, summary.getNextTierTarget());
        assertEquals(1, summary.getReferralsRemainingForNextTier());
    }

    @Test
    void redeemCode_successfulRedemption_unlocksReferrerTier() {
        // User #1 currently has 2 active referrals (needs 3 for Connector TIER_2)
        String user1Code = referralService.getOrCreateReferralCode(1L);

        // User #33 redeems User #1's code
        Map<String, Object> result = referralService.redeemCode(33L, user1Code, "device-android-33");

        assertNotNull(result);
        assertEquals(true, result.get("success"));
        assertEquals(10_000L, result.get("bonusRewardIdr"));
        assertEquals(500, result.get("bonusXp"));

        // Check User #1's updated summary - now 3 active referrals -> TIER_2 unlocked!
        ReferralSummaryDto user1Summary = referralService.getSummary(1L);
        assertEquals(3, user1Summary.getActiveReferrals());
        assertEquals("Connector", user1Summary.getCurrentTierName());

        ReferralTierDto tier2 = user1Summary.getTiers().stream()
                .filter(t -> "TIER_2".equals(t.getTierId()))
                .findFirst()
                .orElse(null);
        assertNotNull(tier2);
        assertTrue(tier2.isUnlocked());
        assertFalse(tier2.isClaimed());
    }

    @Test
    void redeemCode_preventSelfReferral() {
        String user1Code = referralService.getOrCreateReferralCode(1L);

        IllegalArgumentException ex = assertThrows(IllegalArgumentException.class, () ->
                referralService.redeemCode(1L, user1Code, "device-1")
        );
        assertTrue(ex.getMessage().contains("own referral code"));
    }

    @Test
    void redeemCode_preventDuplicateRedemption() {
        String user1Code = referralService.getOrCreateReferralCode(1L);

        // First redemption by user #44 succeeds
        referralService.redeemCode(44L, user1Code, "device-44");

        // Second redemption by user #44 fails
        IllegalStateException ex = assertThrows(IllegalStateException.class, () ->
                referralService.redeemCode(44L, user1Code, "device-44-b")
        );
        assertTrue(ex.getMessage().contains("already redeemed"));
    }

    @Test
    void redeemCode_preventDeviceAbuse() {
        String user1Code = referralService.getOrCreateReferralCode(1L);

        // User #55 redeems on device-farm-99
        referralService.redeemCode(55L, user1Code, "device-farm-99");

        // User #56 attempts redemption on the same device-farm-99
        IllegalStateException ex = assertThrows(IllegalStateException.class, () ->
                referralService.redeemCode(56L, user1Code, "device-farm-99")
        );
        assertTrue(ex.getMessage().contains("device has already redeemed"));
    }

    @Test
    void claimTierReward_successfulClaim() {
        // User #1 unlocks TIER_2 with a 3rd referral from user #66
        String user1Code = referralService.getOrCreateReferralCode(1L);
        referralService.redeemCode(66L, user1Code, "device-66");

        // Claim TIER_2
        ClaimRewardResultDto claimResult = referralService.claimTierReward(1L, "TIER_2");

        assertNotNull(claimResult);
        assertTrue(claimResult.isSuccess());
        assertEquals("Connector", claimResult.getTierName());
        assertEquals(35000L, claimResult.getCashBonusIdr());
        assertEquals(1500, claimResult.getXpBonus());

        // Subsequent claim of TIER_2 should throw IllegalStateException (already claimed)
        assertThrows(IllegalStateException.class, () ->
                referralService.claimTierReward(1L, "TIER_2")
        );
    }

    @Test
    void claimTierReward_failsWhenLocked() {
        // User #1 attempts to claim TIER_4 (Legend, 10 referrals) when they only have 2
        assertThrows(IllegalStateException.class, () ->
                referralService.claimTierReward(1L, "TIER_4")
        );
    }
}
