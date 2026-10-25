package com.peggy.business.referral.service;

import com.peggy.business.referral.dto.*;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.stream.Collectors;

@Slf4j
@Service
public class ReferralService {

    // Base URL for invite links
    private static final String INVITE_BASE_URL = "https://peggy.app/join?ref=";

    // userId -> referralCode
    private final Map<Long, String> userCodeMap = new ConcurrentHashMap<>();
    // referralCode -> userId (referrer)
    private final Map<String, Long> codeUserMap = new ConcurrentHashMap<>();

    // userId -> list of referral records (where user is referrer)
    private final Map<Long, List<ReferralRecordDto>> referralsMap = new ConcurrentHashMap<>();

    // userId -> set of claimed tier IDs
    private final Map<Long, Set<String>> userClaimedTiers = new ConcurrentHashMap<>();

    // userId -> code they redeemed (referee info)
    private final Map<Long, String> userRedeemedCode = new ConcurrentHashMap<>();
    private final Map<Long, Long> userRedeemedAt = new ConcurrentHashMap<>();

    // deviceId -> userId (for device anti-abuse)
    private final Map<String, Long> deviceRedemptions = new ConcurrentHashMap<>();

    public ReferralService() {
        seedInitialData();
    }

    private void seedInitialData() {
        // Pre-seed User #1 with code PEGGY-HERO1
        String code1 = "PEGGY-HERO1";
        userCodeMap.put(1L, code1);
        codeUserMap.put(code1, 1L);

        // Pre-seed User #2 with code PEGGY-SAVER2
        String code2 = "PEGGY-SAVER2";
        userCodeMap.put(2L, code2);
        codeUserMap.put(code2, 2L);

        // Seed 2 existing referrals for User #1 so they have real progress (2 / 3 for Connector)
        List<ReferralRecordDto> list1 = new ArrayList<>();
        list1.add(ReferralRecordDto.builder()
                .id(UUID.randomUUID().toString())
                .referrerUserId(1L)
                .refereeUserId(101L)
                .refereeName("Rina Wijaya")
                .maskedContact("rina***@gmail.com")
                .referralCode(code1)
                .status("COMPLETED")
                .rewardEarnedIdr(10000L)
                .xpEarned(500)
                .joinedAt(System.currentTimeMillis() - 86400000L * 5)
                .completedAt(System.currentTimeMillis() - 86400000L * 4)
                .build());

        list1.add(ReferralRecordDto.builder()
                .id(UUID.randomUUID().toString())
                .referrerUserId(1L)
                .refereeUserId(102L)
                .refereeName("Budi Pratama")
                .maskedContact("+62 812-****-8821")
                .referralCode(code1)
                .status("ACTIVE")
                .rewardEarnedIdr(10000L)
                .xpEarned(500)
                .joinedAt(System.currentTimeMillis() - 86400000L * 2)
                .completedAt(System.currentTimeMillis() - 86400000L * 1)
                .build());

        referralsMap.put(1L, list1);

        // User #1 has claimed TIER_1
        Set<String> claimed1 = ConcurrentHashMap.newKeySet();
        claimed1.add("TIER_1");
        userClaimedTiers.put(1L, claimed1);
    }

    /**
     * Gets or deterministically generates the user's referral code.
     */
    public String getOrCreateReferralCode(Long userId) {
        if (userId == null) userId = 1L;
        return userCodeMap.computeIfAbsent(userId, uid -> {
            String code = generateReferralCode(uid);
            codeUserMap.put(code, uid);
            return code;
        });
    }

    private String generateReferralCode(Long userId) {
        String chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        StringBuilder sb = new StringBuilder("PEGGY-");
        sb.append("U").append(userId);
        long seed = System.currentTimeMillis() ^ (userId * 31);
        for (int i = 0; i < 4; i++) {
            int idx = (int) (Math.abs(seed >> (i * 5)) % chars.length());
            sb.append(chars.charAt(idx));
        }
        return sb.toString();
    }

    /**
     * Build standard tier definitions configured for Peggy ecosystem.
     */
    public List<ReferralTierDto> getTierDefinitions(Long userId, int completedReferrals) {
        Set<String> claimed = userClaimedTiers.getOrDefault(userId, Collections.emptySet());

        List<ReferralTierDto> tiers = new ArrayList<>();

        tiers.add(ReferralTierDto.builder()
                .tierId("TIER_1")
                .name("Starter")
                .requiredReferrals(1)
                .cashBonusIdr(10_000L)
                .xpBonus(500)
                .perkDescription("10,000 IDR Cash + 500 XP + First Invite Badge")
                .badgeIcon("gift")
                .unlocked(completedReferrals >= 1)
                .claimed(claimed.contains("TIER_1"))
                .build());

        tiers.add(ReferralTierDto.builder()
                .tierId("TIER_2")
                .name("Connector")
                .requiredReferrals(3)
                .cashBonusIdr(35_000L)
                .xpBonus(1500)
                .perkDescription("35,000 IDR Cash + 1,500 XP + 7 Days Free Pro")
                .badgeIcon("users")
                .unlocked(completedReferrals >= 3)
                .claimed(claimed.contains("TIER_2"))
                .build());

        tiers.add(ReferralTierDto.builder()
                .tierId("TIER_3")
                .name("Ambassador")
                .requiredReferrals(5)
                .cashBonusIdr(75_000L)
                .xpBonus(3000)
                .perkDescription("75,000 IDR Cash + 3,000 XP + Golden Seahorse Creature")
                .badgeIcon("crown")
                .unlocked(completedReferrals >= 5)
                .claimed(claimed.contains("TIER_3"))
                .build());

        tiers.add(ReferralTierDto.builder()
                .tierId("TIER_4")
                .name("Legend")
                .requiredReferrals(10)
                .cashBonusIdr(200_000L)
                .xpBonus(10000)
                .perkDescription("200,000 IDR Cash + 10,000 XP + Lifetime Pro Badge")
                .badgeIcon("sparkles")
                .unlocked(completedReferrals >= 10)
                .claimed(claimed.contains("TIER_4"))
                .build());

        return tiers;
    }

    /**
     * Get full referral summary for a user.
     */
    public ReferralSummaryDto getSummary(Long userId) {
        if (userId == null) userId = 1L;
        String code = getOrCreateReferralCode(userId);
        String link = INVITE_BASE_URL + code;
        String shareMsg = "Join me on Peggy! Track money, grow your virtual aquascape, and get bonus starter cash with my referral code "
                + code + " " + link;

        List<ReferralRecordDto> records = referralsMap.getOrDefault(userId, Collections.emptyList());
        int total = records.size();
        int active = (int) records.stream().filter(r -> "ACTIVE".equalsIgnoreCase(r.getStatus()) || "COMPLETED".equalsIgnoreCase(r.getStatus())).count();
        int pending = (int) records.stream().filter(r -> "PENDING".equalsIgnoreCase(r.getStatus())).count();

        List<ReferralTierDto> tiers = getTierDefinitions(userId, active);

        // Next tier calculations
        String currentTier = "None";
        String nextTier = "Starter";
        int nextTarget = 1;

        for (ReferralTierDto tier : tiers) {
            if (tier.isUnlocked()) {
                currentTier = tier.getName();
            } else {
                nextTier = tier.getName();
                nextTarget = tier.getRequiredReferrals();
                break;
            }
        }

        int remaining = Math.max(0, nextTarget - active);
        double progress = nextTarget > 0 ? Math.min(1.0, (double) active / nextTarget) : 1.0;

        long totalEarned = tiers.stream().filter(ReferralTierDto::isClaimed).mapToLong(ReferralTierDto::getCashBonusIdr).sum();
        long claimable = tiers.stream().filter(t -> t.isUnlocked() && !t.isClaimed()).mapToLong(ReferralTierDto::getCashBonusIdr).sum();
        int totalXp = tiers.stream().filter(ReferralTierDto::isClaimed).mapToInt(ReferralTierDto::getXpBonus).sum();

        boolean hasRedeemed = userRedeemedCode.containsKey(userId);

        return ReferralSummaryDto.builder()
                .userId(userId)
                .referralCode(code)
                .inviteLink(link)
                .shareMessage(shareMsg)
                .totalReferrals(total)
                .activeReferrals(active)
                .pendingReferrals(pending)
                .totalEarnedRewardIdr(totalEarned)
                .claimableRewardIdr(claimable)
                .totalXpEarned(totalXp)
                .currentTierName(currentTier)
                .nextTierName(nextTier)
                .nextTierTarget(nextTarget)
                .referralsRemainingForNextTier(remaining)
                .progressPercentage(progress)
                .tiers(tiers)
                .recentReferrals(records)
                .hasRedeemedCode(hasRedeemed)
                .redeemedCode(userRedeemedCode.get(userId))
                .redeemedAt(userRedeemedAt.get(userId))
                .build();
    }

    /**
     * Redeem referral code with fraud and abuse prevention.
     */
    public synchronized Map<String, Object> redeemCode(Long userId, String code, String deviceId) {
        if (userId == null) userId = 1L;
        if (code == null || code.trim().isEmpty()) {
            throw new IllegalArgumentException("Referral code cannot be empty");
        }

        String normalizedCode = code.trim().toUpperCase();

        // 1. Check if user already redeemed a code
        if (userRedeemedCode.containsKey(userId)) {
            throw new IllegalStateException("You have already redeemed a referral code (" + userRedeemedCode.get(userId) + ")");
        }

        // 2. Identify referrer
        Long referrerId = codeUserMap.get(normalizedCode);
        if (referrerId == null) {
            // Check if matches pattern
            for (Map.Entry<Long, String> entry : userCodeMap.entrySet()) {
                if (entry.getValue().equalsIgnoreCase(normalizedCode)) {
                    referrerId = entry.getKey();
                    break;
                }
            }
        }

        if (referrerId == null) {
            throw new IllegalArgumentException("Invalid referral code: " + normalizedCode);
        }

        // 3. Prevent self-referral
        if (referrerId.equals(userId)) {
            throw new IllegalArgumentException("You cannot redeem your own referral code");
        }

        // 4. Anti-abuse: device check
        if (deviceId != null && !deviceId.isBlank()) {
            Long existingDeviceUser = deviceRedemptions.get(deviceId);
            if (existingDeviceUser != null && !existingDeviceUser.equals(userId)) {
                log.warn("Device {} already redeemed referral for user {}, potential multi-account farming attempt by user {}",
                        deviceId, existingDeviceUser, userId);
                throw new IllegalStateException("This device has already redeemed a referral code on another account");
            }
            deviceRedemptions.put(deviceId, userId);
        }

        // 5. Record redemption
        long now = System.currentTimeMillis();
        userRedeemedCode.put(userId, normalizedCode);
        userRedeemedAt.put(userId, now);

        // Add record to referrer's list
        ReferralRecordDto record = ReferralRecordDto.builder()
                .id(UUID.randomUUID().toString())
                .referrerUserId(referrerId)
                .refereeUserId(userId)
                .refereeName("Friend #" + userId)
                .maskedContact("user" + userId + "@***.com")
                .referralCode(normalizedCode)
                .status("COMPLETED")
                .rewardEarnedIdr(10_000L)
                .xpEarned(500)
                .joinedAt(now)
                .completedAt(now)
                .build();

        referralsMap.computeIfAbsent(referrerId, k -> new ArrayList<>()).add(0, record);

        log.info("User {} successfully redeemed referral code {} from referrer {}", userId, normalizedCode, referrerId);

        Map<String, Object> result = new HashMap<>();
        result.put("success", true);
        result.put("referralCode", normalizedCode);
        result.put("referrerId", referrerId);
        result.put("bonusRewardIdr", 10_000L);
        result.put("bonusXp", 500);
        result.put("message", "Referral code applied! You received a 10,000 IDR starter bonus and 500 XP.");
        result.put("redeemedAt", now);

        return result;
    }

    /**
     * Claim unlocked tier reward.
     */
    public synchronized ClaimRewardResultDto claimTierReward(Long userId, String tierId) {
        if (userId == null) userId = 1L;
        if (tierId == null || tierId.isBlank()) {
            throw new IllegalArgumentException("Tier ID cannot be blank");
        }

        List<ReferralRecordDto> records = referralsMap.getOrDefault(userId, Collections.emptyList());
        int active = (int) records.stream().filter(r -> "ACTIVE".equalsIgnoreCase(r.getStatus()) || "COMPLETED".equalsIgnoreCase(r.getStatus())).count();

        List<ReferralTierDto> tiers = getTierDefinitions(userId, active);
        ReferralTierDto target = tiers.stream()
                .filter(t -> t.getTierId().equalsIgnoreCase(tierId))
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Unknown tier ID: " + tierId));

        if (!target.isUnlocked()) {
            throw new IllegalStateException("Tier " + target.getName() + " is not unlocked yet. Requires "
                    + target.getRequiredReferrals() + " referrals (current: " + active + ")");
        }

        Set<String> claimed = userClaimedTiers.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet());
        if (claimed.contains(target.getTierId())) {
            throw new IllegalStateException("Tier " + target.getName() + " reward has already been claimed");
        }

        claimed.add(target.getTierId());
        long now = System.currentTimeMillis();

        log.info("User {} claimed reward for tier {}: {} IDR, {} XP",
                userId, target.getName(), target.getCashBonusIdr(), target.getXpBonus());

        return ClaimRewardResultDto.builder()
                .success(true)
                .tierId(target.getTierId())
                .tierName(target.getName())
                .cashBonusIdr(target.getCashBonusIdr())
                .xpBonus(target.getXpBonus())
                .message("Successfully claimed " + target.getName() + " reward: " + target.getCashBonusIdr() + " IDR & " + target.getXpBonus() + " XP!")
                .claimedAt(now)
                .build();
    }
}
