import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/subscription_plan.dart';
import 'package:peggy/domain/services/subscription_service.dart';
import 'package:peggy/presentation/widgets/pro_badge.dart';

/// Full-featured Subscription and Pro Plan Tier Hub.
///
/// Provides plan comparison, billing period toggle, AI token credit meter,
/// simulated In-App Purchase flow (Google Play / App Store), promo code redemption,
/// and instant developer sandbox switcher.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  final SubscriptionService _subService = SubscriptionService();
  SubscriptionBillingPeriod _selectedPeriod = SubscriptionBillingPeriod.yearly;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _subService.initialize();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ValueListenableBuilder<UserSubscription>(
      valueListenable: _subService.subscriptionNotifier,
      builder: (context, currentSub, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Membership & Plans'),
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.bug_report_outlined),
                tooltip: 'Developer Sandbox',
                onPressed: () => _showSandboxSwitcher(context, currentSub),
              ),
              IconButton(
                icon: const Icon(Icons.confirmation_number_outlined),
                tooltip: 'Redeem Promo Code',
                onPressed: () => _showPromoCodeModal(context),
              ),
            ],
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Active Plan Hero Card
                _buildActivePlanCard(context, currentSub, isDark),
                const SizedBox(height: 20),

                // 2. AI Token Credit Tracker
                _buildAiTokenTrackerCard(context, currentSub, isDark),
                const SizedBox(height: 24),

                // 3. Billing Cycle Selector
                _buildBillingPeriodSelector(context, isDark),
                const SizedBox(height: 20),

                // 4. Plan Cards (Free, Pro, Ultimate)
                _buildPlanCards(context, currentSub, isDark),
                const SizedBox(height: 28),

                // 5. Feature Comparison Matrix
                _buildFeatureComparisonSection(context, isDark),
                const SizedBox(height: 24),

                // 6. Restore & Legal Footer
                _buildFooterSection(context),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================================================
  // 1. ACTIVE PLAN HERO CARD
  // =========================================================================

  Widget _buildActivePlanCard(
    BuildContext context,
    UserSubscription sub,
    bool isDark,
  ) {
    final isPro = sub.isPro;
    final isUltimate = sub.isUltimate;

    final gradientColors = isUltimate
        ? const [Color(0xFF6B21A8), Color(0xFF9333EA)]
        : isPro
            ? const [Color(0xFF065F46), Color(0xFF059669)]
            : [
                isDark ? const Color(0xFF1E293B) : const Color(0xFF334155),
                isDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
              ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isUltimate
                        ? Icons.diamond_rounded
                        : isPro
                            ? Icons.star_rounded
                            : Icons.shield_outlined,
                    color: Colors.amberAccent,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    sub.tier.displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              ProBadge(tier: sub.tier),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isUltimate
                ? 'Unlimited AI intelligence, shared wallets, and VIP perks enabled.'
                : isPro
                    ? 'All pro intelligence, reports, and high-quota AI copilot active.'
                    : 'Standard personal tracking ledger with basic quotas.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),

          // Metadata row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BILLING STATUS',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub.validUntil == null
                        ? 'Lifetime Access'
                        : 'Renews ${DateFormat('d MMM yyyy').format(sub.validUntil!)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (isPro && sub.validUntil != null)
                Row(
                  children: [
                    Text(
                      sub.autoRenew ? 'Auto-Renew ON' : 'Expires Soon',
                      style: TextStyle(
                        color: sub.autoRenew ? Colors.white70 : Colors.amberAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Switch(
                      value: sub.autoRenew,
                      activeColor: Colors.amberAccent,
                      onChanged: (val) async {
                        await _subService.simulateCancelAutoRenew();
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. AI TOKEN CREDIT METER
  // =========================================================================

  Widget _buildAiTokenTrackerCard(
    BuildContext context,
    UserSubscription sub,
    bool isDark,
  ) {
    final remaining = sub.remainingAiCredits;
    final total = sub.aiCreditsMonthlyLimit;
    final ratio = sub.aiCreditsUsageRatio;
    final isUnlimited = sub.isUltimate;
    final daysUntilReset = sub.aiCreditsResetDate.difference(DateTime.now()).inDays;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.grey.withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, color: Color(0xFF10B981), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Gemini AI Copilot Quota',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isUnlimited ? 'UNLIMITED' : '$remaining / $total LEFT',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: isUnlimited ? 0.05 : ratio,
              minHeight: 8,
              backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                ratio > 0.9 ? Colors.redAccent : const Color(0xFF10B981),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Footer note
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isUnlimited
                    ? 'Fair usage policy applies.'
                    : 'Refills in ${daysUntilReset <= 0 ? 1 : daysUntilReset} days (${DateFormat('d MMM').format(sub.aiCreditsResetDate)})',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              InkWell(
                onTap: () => _showPromoCodeModal(context),
                child: const Text(
                  '+ Boost Quota',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 3. BILLING PERIOD SELECTOR
  // =========================================================================

  Widget _buildBillingPeriodSelector(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildPeriodTab(
              SubscriptionBillingPeriod.monthly,
              'Monthly',
              isDark,
            ),
          ),
          Expanded(
            child: _buildPeriodTab(
              SubscriptionBillingPeriod.yearly,
              'Yearly (-28%)',
              isDark,
              highlight: true,
            ),
          ),
          Expanded(
            child: _buildPeriodTab(
              SubscriptionBillingPeriod.lifetime,
              'Lifetime',
              isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodTab(
    SubscriptionBillingPeriod period,
    String label,
    bool isDark, {
    bool highlight = false,
  }) {
    final isSelected = _selectedPeriod == period;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedPeriod = period;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF0F172A) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? (highlight ? const Color(0xFF10B981) : (isDark ? Colors.white : Colors.black87))
                : (isDark ? Colors.grey[400] : Colors.grey[600]),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 4. PLAN CARDS
  // =========================================================================

  Widget _buildPlanCards(
    BuildContext context,
    UserSubscription currentSub,
    bool isDark,
  ) {
    String proPriceText = '';
    String proSubText = '';
    if (_selectedPeriod == SubscriptionBillingPeriod.monthly) {
      proPriceText = 'Rp 29.000';
      proSubText = 'per month, cancel anytime';
    } else if (_selectedPeriod == SubscriptionBillingPeriod.yearly) {
      proPriceText = 'Rp 249.000';
      proSubText = 'Rp 20.750/mo, billed annually (Save 28%)';
    } else {
      proPriceText = 'Rp 399.000';
      proSubText = 'one-time purchase for Pro forever';
    }

    String ultimatePriceText = '';
    String ultimateSubText = '';
    if (_selectedPeriod == SubscriptionBillingPeriod.monthly) {
      ultimatePriceText = 'Rp 59.000';
      ultimateSubText = 'per month, family & unlimited AI';
    } else if (_selectedPeriod == SubscriptionBillingPeriod.yearly) {
      ultimatePriceText = 'Rp 499.000';
      ultimateSubText = 'billed annually (Save 30%)';
    } else {
      ultimatePriceText = 'Rp 599.000';
      ultimateSubText = 'one-time VIP lifetime access';
    }

    return Column(
      children: [
        // PRO CARD (Highlighted)
        _buildTierCard(
          context,
          title: 'Peggy Pro',
          badgeText: 'MOST POPULAR',
          price: proPriceText,
          subPrice: proSubText,
          isCurrent: currentSub.tier == SubscriptionTier.pro,
          accentColor: const Color(0xFF10B981),
          bulletPoints: const [
            'Unlimited Pockets & Subpocket Envelopes',
            '500 monthly Gemini AI Copilot queries & OCR',
            'Bank-Grade Encrypted PDF & Multi-Sheet Excel Exports',
            'Credit Bureau Score (300-850) & What-If Simulator',
            'OLED Midnight True Black & Custom Accent Themes',
            'Encrypted Cloud Backup & Disaster Recovery',
          ],
          buttonLabel: currentSub.tier == SubscriptionTier.pro
              ? 'Current Plan'
              : 'Upgrade to Pro',
          onAction: currentSub.tier == SubscriptionTier.pro
              ? null
              : () => _executePurchaseSimulation(
                    SubscriptionTier.pro,
                    _selectedPeriod,
                    proPriceText,
                  ),
          isDark: isDark,
          highlight: true,
        ),
        const SizedBox(height: 16),

        // ULTIMATE CARD
        _buildTierCard(
          context,
          title: 'Peggy Ultimate',
          badgeText: 'VIP & FAMILY',
          price: ultimatePriceText,
          subPrice: ultimateSubText,
          isCurrent: currentSub.tier == SubscriptionTier.ultimate,
          accentColor: const Color(0xFF8B5CF6),
          bulletPoints: const [
            'Everything included in Peggy Pro',
            'Unlimited Gemini AI Copilot Queries (No Monthly Cap)',
            'Multi-User Shared Pocket Collaboration (Up to 10 members)',
            'Unlimited Cloud Backup Vault Snapshots',
            'Exclusive VIP Aquascape Legendary Creature Skins',
            'Direct Priority Support Channel',
          ],
          buttonLabel: currentSub.tier == SubscriptionTier.ultimate
              ? 'Current Plan'
              : 'Get Ultimate',
          onAction: currentSub.tier == SubscriptionTier.ultimate
              ? null
              : () => _executePurchaseSimulation(
                    SubscriptionTier.ultimate,
                    _selectedPeriod,
                    ultimatePriceText,
                  ),
          isDark: isDark,
          highlight: false,
        ),
        const SizedBox(height: 16),

        // FREE CARD
        _buildTierCard(
          context,
          title: 'Peggy Free',
          price: 'Rp 0',
          subPrice: 'Free forever for basic personal tracking',
          isCurrent: currentSub.tier == SubscriptionTier.free,
          accentColor: Colors.grey,
          bulletPoints: const [
            'Up to 3 Personal Pockets',
            '10 Gemini AI Copilot queries per month',
            'Standard CSV data export',
            'Basic Safe-to-Spend calculations',
            'Standard transaction categorizations',
          ],
          buttonLabel: currentSub.tier == SubscriptionTier.free
              ? 'Current Plan'
              : 'Downgrade to Free',
          onAction: currentSub.tier == SubscriptionTier.free
              ? null
              : () async {
                  await _subService.setTierForDebug(SubscriptionTier.free);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Switched to Peggy Free plan')),
                    );
                  }
                },
          isDark: isDark,
          highlight: false,
        ),
      ],
    );
  }

  Widget _buildTierCard(
    BuildContext context, {
    required String title,
    String? badgeText,
    required String price,
    required String subPrice,
    required bool isCurrent,
    required Color accentColor,
    required List<String> bulletPoints,
    required String buttonLabel,
    required VoidCallback? onAction,
    required bool isDark,
    bool highlight = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight
              ? accentColor
              : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.withValues(alpha: 0.15)),
          width: highlight ? 2 : 1,
        ),
        boxShadow: highlight
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.15),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                price,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          Text(
            subPrice,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Bullet points
          ...bulletPoints.map((point) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 16, color: accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        point,
                        style: const TextStyle(fontSize: 13, height: 1.3),
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 16),

          // Button
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: isCurrent
                    ? Colors.grey.withValues(alpha: 0.2)
                    : accentColor,
                foregroundColor: isCurrent ? Colors.grey[400] : Colors.white,
                elevation: isCurrent ? 0 : 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                buttonLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 5. FEATURE COMPARISON MATRIX
  // =========================================================================

  Widget _buildFeatureComparisonSection(BuildContext context, bool isDark) {
    final features = SubscriptionFeatureItem.defaultFeatures();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Feature Matrix Comparison',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Compare capabilities across all 3 membership tiers',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          ...features.map((feat) => Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(feat.icon, size: 16, color: const Color(0xFF10B981)),
                        const SizedBox(width: 8),
                        Text(
                          feat.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      feat.quotaText ?? feat.description,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. FOOTER SECTION
  // =========================================================================

  Widget _buildFooterSection(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _isProcessing ? null : _executeRestorePurchases,
              icon: const Icon(Icons.restore_rounded, size: 16),
              label: const Text('Restore Purchases'),
            ),
            const Text('•', style: TextStyle(color: Colors.grey)),
            TextButton.icon(
              onPressed: () => _showPromoCodeModal(context),
              icon: const Icon(Icons.vpn_key_outlined, size: 16),
              label: const Text('Redeem Code'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Peggy is a money management and offline financial tracking application. Subscriptions unlock intelligence and reporting features. Terms and Privacy Policy apply.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[500],
            height: 1.4,
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // ACTIONS: SIMULATED IN-APP PURCHASE MODAL
  // =========================================================================

  Future<void> _executePurchaseSimulation(
    SubscriptionTier tier,
    SubscriptionBillingPeriod period,
    String priceText,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SimulatedGooglePlaySheet(
        tier: tier,
        period: period,
        priceText: priceText,
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isProcessing = true);
      // Simulate store delay
      await Future.delayed(const Duration(milliseconds: 700));
      await _subService.simulateUpgrade(tier: tier, period: period);

      if (mounted) {
        setState(() => _isProcessing = false);
        _showCelebrationDialog(context, tier);
      }
    }
  }

  Future<void> _executeRestorePurchases() async {
    setState(() => _isProcessing = true);
    await Future.delayed(const Duration(milliseconds: 600));
    final restored = await _subService.simulateRestorePurchases();
    if (mounted) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Purchases restored: active plan is ${restored.tier.displayName}'),
        ),
      );
    }
  }

  void _showCelebrationDialog(BuildContext context, SubscriptionTier tier) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF10B981),
              size: 56,
            ),
            const SizedBox(height: 16),
            Text(
              'Welcome to ${tier.displayName}!',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your subscription is active. All premium intelligence features, high AI credit limits, and bank-grade statements are unlocked.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Start Exploring'),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // ACTIONS: PROMO CODE REDEMPTION MODAL
  // =========================================================================

  void _showPromoCodeModal(BuildContext context) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(ctx).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Redeem Promotional Code',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter your voucher or beta access code below:',
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'e.g. PEGGYPRO2026',
                  prefixIcon: const Icon(Icons.confirmation_number_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('PEGGYPRO2026'),
                    onPressed: () => controller.text = 'PEGGYPRO2026',
                  ),
                  ActionChip(
                    label: const Text('VIPLIFETIME'),
                    onPressed: () => controller.text = 'VIPLIFETIME',
                  ),
                  ActionChip(
                    label: const Text('AICREDIT100'),
                    onPressed: () => controller.text = 'AICREDIT100',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final code = controller.text.trim();
                    if (code.isEmpty) return;
                    try {
                      final res = await _subService.redeemPromoCode(code);
                      if (context.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF10B981),
                            content: Text(res['message']?.toString() ?? 'Code redeemed!'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.redAccent,
                            content: Text(e.toString().replaceAll('Exception: ', '')),
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Redeem Code', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // ACTIONS: DEVELOPER SANDBOX SWITCHER
  // =========================================================================

  void _showSandboxSwitcher(BuildContext context, UserSubscription currentSub) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(ctx).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🛠️ Developer Sandbox Tier Switcher',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Instantly switch active tier states to test feature gates & UI behaviors:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.shield_outlined, color: Colors.grey),
              title: const Text('Peggy Free'),
              subtitle: const Text('3 pockets, 10 AI credits, CSV export only'),
              trailing: currentSub.tier == SubscriptionTier.free
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () async {
                await _subService.setTierForDebug(SubscriptionTier.free);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_rounded, color: Color(0xFF10B981)),
              title: const Text('Peggy Pro'),
              subtitle: const Text('Unlimited pockets, 500 AI credits, PDF/Excel'),
              trailing: currentSub.tier == SubscriptionTier.pro
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () async {
                await _subService.setTierForDebug(SubscriptionTier.pro);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.diamond_rounded, color: Color(0xFF8B5CF6)),
              title: const Text('Peggy Ultimate'),
              subtitle: const Text('Unlimited AI credits, shared wallets, VIP perks'),
              trailing: currentSub.tier == SubscriptionTier.ultimate
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () async {
                await _subService.setTierForDebug(SubscriptionTier.ultimate);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Simulated Google Play / Apple Store In-App Purchase bottom sheet.
class _SimulatedGooglePlaySheet extends StatelessWidget {
  final SubscriptionTier tier;
  final SubscriptionBillingPeriod period;
  final String priceText;

  const _SimulatedGooglePlaySheet({
    required this.tier,
    required this.period,
    required this.priceText,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Image.network(
                'https://cdn-icons-png.flaticon.com/512/888/888857.png',
                width: 24,
                height: 24,
                errorBuilder: (_, __, ___) => const Icon(Icons.shop, color: Colors.green),
              ),
              const SizedBox(width: 8),
              const Text(
                'Google Play Billing Simulator',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${tier.displayName} (${period.displayName})',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Starting today • $priceText',
            style: const TextStyle(fontSize: 14, color: Color(0xFF10B981), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.payment_rounded, size: 20, color: Colors.grey),
              const SizedBox(width: 10),
              const Text('Google Play Balance: Rp 1.500.000', style: TextStyle(fontSize: 13)),
              const Spacer(),
              Text('Change', style: TextStyle(fontSize: 12, color: Colors.blue[400])),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF01875F), // Google Play green
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.fingerprint_rounded, size: 20),
                  SizedBox(width: 8),
                  Text('1-Tap Buy', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
