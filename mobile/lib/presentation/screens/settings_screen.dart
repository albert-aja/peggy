import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/category_management_screen.dart';
import 'package:peggy/presentation/screens/master_data_requests_screen.dart';
import 'package:flutter/services.dart';
import 'package:peggy/presentation/screens/expense_groups_screen.dart';
import 'package:peggy/presentation/screens/recurring_screen.dart';
import 'package:peggy/presentation/screens/currency_exchange_screen.dart';
import 'package:peggy/presentation/screens/what_if_simulation_screen.dart';
import 'package:peggy/presentation/screens/credit_score_screen.dart';
import 'package:peggy/presentation/screens/shared_wallet_hub_screen.dart';
import 'package:peggy/presentation/screens/investment_portfolio_screen.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/app_lock_service.dart';
import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:peggy/domain/services/auth_service.dart';
import 'package:peggy/presentation/screens/estatement_import_screen.dart';
import 'package:peggy/presentation/screens/support_center_screen.dart';
import 'package:peggy/presentation/screens/email_digest_screen.dart';
import 'package:peggy/presentation/screens/active_devices_screen.dart';
import 'package:peggy/presentation/screens/security_alerts_screen.dart';
import 'package:peggy/domain/services/fraud_detection_service.dart';
import 'package:peggy/presentation/screens/realtime_playground_screen.dart';
import 'package:peggy/presentation/screens/referral_screen.dart';
import 'package:peggy/presentation/screens/deep_link_playground_screen.dart';
import 'package:peggy/presentation/screens/export_data_screen.dart';
import 'package:peggy/presentation/screens/home_screen_widget_hub_screen.dart';
import 'package:peggy/presentation/screens/bank_notification_listener_screen.dart';
import 'package:peggy/presentation/screens/pdf_passcode_keychain_screen.dart';
import 'package:peggy/presentation/screens/encrypted_backup_restore_screen.dart';
import 'package:peggy/domain/services/step_up_auth_service.dart';
import 'package:peggy/presentation/screens/data_quality_screen.dart';
import 'package:peggy/core/services/timezone_service.dart';
import 'package:peggy/presentation/screens/subscription_screen.dart';
import 'package:peggy/domain/services/subscription_service.dart';
import 'package:peggy/presentation/widgets/pro_badge.dart';
import 'package:peggy/data/models/subscription_plan.dart';
import 'package:peggy/presentation/widgets/orphan_reclaimer_sheet.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/domain/services/receipt_attestation_service.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_sheet.dart';
import 'package:peggy/data/models/feature_flag_config.dart';
import 'package:peggy/domain/services/feature_flag_service.dart';
import 'package:peggy/presentation/widgets/snooze_digest_modal_sheet.dart';
import 'package:peggy/presentation/screens/personalization_privacy_screen.dart';
import 'package:peggy/presentation/screens/feature_center_screen.dart';
import 'package:peggy/presentation/screens/auto_categorization_rules_screen.dart';
import 'package:peggy/presentation/widgets/form_discard_protection.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SupabaseAuthService _authService = SupabaseAuthService();
  final AppLockService _lockService = AppLockService();
  final PeepShieldService _peepShield = PeepShieldService();
  final AuthService _localAuthService = AuthService();
  final StepUpAuthService _stepUpService = StepUpAuthService();
  final SubscriptionService _subscriptionService = SubscriptionService();
  String _currentTimezone = 'Asia/Jakarta';
  bool _isAutoTimezone = true;

  @override
  void initState() {
    super.initState();
    _subscriptionService.initialize();
    _stepUpService.initialize();
    _lockService.initialize().then((_) {
      if (mounted) setState(() {});
    });
    FraudDetectionService().getAlerts();
    _loadTimezone();
  }

  Future<void> _loadTimezone() async {
    final tz = await TimezoneService().getTimezone();
    final isAuto = await TimezoneService().isAutoTimezone();
    if (mounted) {
      setState(() {
        _currentTimezone = tz;
        _isAutoTimezone = isAuto;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentUser = _authService.currentUser;
    final displayName =
        currentUser?.userMetadata?['display_name'] as String? ?? 'User';
    final avatarUrl = currentUser?.userMetadata?['avatar_url'] as String?;
    final email = currentUser?.email ?? 'No email';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: Text(
          l10n?.settingsTitle ?? 'Settings',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
        ),
        elevation: 0,
      ),
      body: ValueListenableBuilder<UserSubscription>(
        valueListenable: _subscriptionService.subscriptionNotifier,
        builder: (context, currentSub, _) {
          return SingleChildScrollView(
            child: Column(
              children: [
                // Profile Section
                Container(
                  padding: const EdgeInsets.all(24),
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          _UserAvatar(
                            radius: 46,
                            avatarUrl: avatarUrl,
                            fallbackName: displayName,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: () => _showEditProfileDialog(context, displayName, avatarUrl),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(Icons.edit, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            displayName,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ProBadge(
                            tier: currentSub.tier,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showEditProfileDialog(context, displayName, avatarUrl),
                        icon: const Icon(Icons.person_outline, size: 18),
                        label: const Text('Edit Profile & Avatar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Membership & Subscription Banner
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: currentSub.isPro
                          ? const [Color(0xFF065F46), Color(0xFF059669)]
                          : [
                              Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFF334155),
                              Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFF1E293B),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: (currentSub.isPro ? const Color(0xFF10B981) : Colors.black).withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          currentSub.isPro ? Icons.star_rounded : Icons.shield_outlined,
                          color: Colors.amberAccent,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  currentSub.tier.displayName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                ProBadge(tier: currentSub.tier, isSmall: true),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currentSub.isPro
                                  ? '${currentSub.remainingAiCredits} AI credits left • All tools unlocked'
                                  : 'Upgrade to unlock full PDF reports & 500 AI credits',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: currentSub.isPro ? Colors.white : const Color(0xFF10B981),
                          foregroundColor: currentSub.isPro ? const Color(0xFF065F46) : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          currentSub.isPro ? 'Manage' : 'Upgrade',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Features & Management
                _buildSettingSection(
                  title: 'Data & Management',
                  icon: Icons.dashboard_outlined,
                  children: [
                    _buildSettingTile(
                      icon: Icons.extension_outlined,
                      title: 'Feature Center & Optional Packs',
                      subtitle: 'Enable or disable news, intelligence, learning, & aquascape',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'MODULAR',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const FeatureCenterScreen(),
                          ),
                        );
                      },
                    ),
                    _buildSettingTile(
                      icon: Icons.auto_fix_high_rounded,
                      title: 'Auto-Categorization Rules',
                      subtitle: 'Custom regex keyword triggers for automatic categorization',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'RULES',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AutoCategorizationRulesScreen(),
                          ),
                        );
                      },
                    ),
                    _buildSettingTile(
                      icon: Icons.diamond_outlined,
                      title: 'Subscription & Membership',
                      subtitle: currentSub.isPro
                          ? 'Manage ${currentSub.tier.displayName} plan & AI credits'
                          : 'Explore Peggy Pro, limits, and pricing',
                      trailing: ProBadge(tier: currentSub.tier, isSmall: true),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SubscriptionScreen(),
                          ),
                        );
                      },
                    ),
                    _buildSettingTile(
                      icon: Icons.folder_special_outlined,
                      title: 'Expense Groups',
                      subtitle: 'Manage vacation, event, or project budgets',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ExpenseGroupsScreen(),
                          ),
                        );
                      },
                    ),
                _buildSettingTile(
                  icon: Icons.repeat,
                  title: 'Recurring Transactions',
                  subtitle: 'Automated recurring subscriptions and bills',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RecurringScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.wb_sunny_outlined,
                  title: 'Smart Snooze Digest',
                  subtitle: 'Morning review of recurring bills waking up with 1-tap options',
                  onTap: () {
                    SnoozeDigestModalSheet.show(context);
                  },
                ),
                _buildSettingTile(
                  icon: Icons.category_outlined,
                  title: 'Categories & Subcategories',
                  subtitle: 'Manage custom categories, subcategories, and budgets',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CategoryManagementScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.receipt_long,
                  title: 'My Data Requests',
                  subtitle: 'View institution and merchant request tickets',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MasterDataRequestsScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.file_download_outlined,
                  title: 'Data Export & Statements (Point 21)',
                  subtitle: 'CSV spreadsheet, monthly PDF e-statement & multi-sheet Excel (.xlsx)',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ExportDataScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.health_and_safety_outlined,
                  title: 'Financial Data Quality Center',
                  subtitle: 'Monitor duplicate purchases, balance reconciliation & categorization health',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DataQualityScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.auto_fix_high_rounded,
                  title: 'Orphan Envelope Reclaimer',
                  subtitle: 'Auto-sweep stranded funds from deleted pocket envelopes & goals',
                  onTap: () {
                    OrphanReclaimerSheet.show(context);
                  },
                ),
                _buildSettingTile(
                  icon: Icons.receipt_long,
                  title: 'Import E-Statement / Mutasi',
                  subtitle: 'Upload PDF, CSV/TXT or paste mutasi text with 1-tap passcode auto-unlock',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EStatementImportScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.mark_email_read_outlined,
                  title: 'Email & Monthly Digest',
                  subtitle: 'Automated monthly intelligence reports & notification preferences',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EmailDigestScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.hub_outlined,
                  title: 'WebSocket & Real-Time Presence',
                  subtitle: 'Live push notifications, toast alerts, and pocket collaborator presence',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RealtimePlaygroundScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.card_giftcard_rounded,
                  title: 'Referrals & Rewards',
                  subtitle: 'Share invite code, progress through tiers, and claim cash bonuses',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ReferralScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.link_rounded,
                  title: 'Deep Linking & Universal Links',
                  subtitle: 'Universal intent routing, peggy:// custom scheme, and bank QRIS handoffs',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DeepLinkPlaygroundScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.widgets_outlined,
                  title: 'Home Screen Widgets (P4)',
                  subtitle: 'Glanceable balance, quick-add shortcuts & Android/iOS home widget sync',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HomeScreenWidgetHubScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Bank Notification Listener (P4)',
                  subtitle: 'Opt-in listener for m-banking & e-wallet push alerts with 1-tap auto-logging',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BankNotificationListenerScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.enhanced_encryption_outlined,
                  title: 'Encrypted Backup & Restore (P4)',
                  subtitle: 'Local AES-256 encrypted snapshot export/import of SQLite DB & preferences',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EncryptedBackupRestoreScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const Divider(height: 1),
            // Settings List
            _buildSettingSection(
              title: l10n?.language ?? 'Language',
              icon: Icons.language,
              children: [
                _buildLanguageOption(context, 'en', l10n?.languageEnglish ?? 'English'),
                _buildLanguageOption(context, 'id', l10n?.languageIndonesian ?? 'Bahasa Indonesia'),
              ],
            ),
            const Divider(height: 1),
            _buildSettingSection(
              title: 'Timezone & Cutoff',
              icon: Icons.schedule_outlined,
              children: [_buildTimezoneOption(context)],
            ),
            const Divider(height: 1),
            _buildSettingSection(
              title: l10n?.appearance ?? 'Appearance',
              icon: Icons.palette,
              children: [_buildThemeOption(context)],
            ),
            const Divider(height: 1),
            _buildSettingSection(
              title: l10n?.currencyLabel ?? 'Currency',
              icon: Icons.attach_money,
              children: [
                _buildCurrencyOption(context),
                _buildSettingTile(
                  icon: Icons.currency_exchange,
                  title: l10n?.exchangeRatesCalculator ?? 'Exchange Rates & Calculator',
                  subtitle: l10n?.exchangeRatesCalculatorDesc ?? 'Live foreign exchange rates & dual currency calculator',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CurrencyExchangeScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.auto_graph_rounded,
                  title: 'What-If Simulator',
                  subtitle: 'Simulate scenario outcomes, inflation, and financial shocks',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WhatIfSimulationScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.speed_rounded,
                  title: 'Credit Bureau Score',
                  subtitle: 'Simulated 300-850 credit rating, SLIK OJK analysis & simulator',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreditScoreScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.groups_rounded,
                  title: 'Shared Wallets',
                  subtitle: 'Collaborative pools, permissions & joint spending',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SharedWalletHubScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingTile(
                  icon: Icons.candlestick_chart_rounded,
                  title: 'Stock & Crypto Portfolio',
                  subtitle: 'Asset holdings, weighted cost-basis, market tickers & watchlist',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const InvestmentPortfolioScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const Divider(height: 1),
            // Security & Privacy Section
            _buildSettingTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Local personalization privacy',
              subtitle: 'Forget local learning, backup protection and diagnostics',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PersonalizationPrivacyScreen(
                    userScope: _authService.currentUser?.id,
                  ),
                ),
              ),
            ),
            _buildSecuritySection(context),
            const Divider(height: 1),
            // Support & Helpdesk Section
            _buildSettingSection(
              title: 'Support & Helpdesk',
              icon: Icons.support_agent_rounded,
              children: [
                _buildSettingTile(
                  icon: Icons.headset_mic_rounded,
                  title: 'Call Center & Support',
                  subtitle: '24/7 Voice Hotline, Live Chat, AI FAQ Bot & Tickets',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SupportCenterScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const Divider(height: 1),
            // Account Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.accountSection ?? 'Account',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSettingTile(
                    icon: Icons.logout,
                    title: l10n?.signOut ?? 'Sign Out',
                    subtitle: l10n?.signOutSubtitle ?? 'Sign out from your account',
                    onTap: () => _handleSignOut(context),
                    isDestructive: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  ),
);
}

  Widget _buildSecuritySection(BuildContext context) {
    return _buildSettingSection(
      title: 'Security & Privacy',
      icon: Icons.shield_outlined,
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.lock_outline, size: 22),
          title: const Text('App Lock', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Require passcode or biometric to access Peggy'),
          value: _lockService.isAppLockEnabled,
          onChanged: (val) async {
            await _lockService.setAppLockEnabled(val);
            setState(() {});
          },
        ),
        if (_lockService.isAppLockEnabled) ...[
          ListTile(
            leading: const Icon(Icons.timer_outlined, size: 22),
            title: const Text('Auto-Lock Timeout'),
            subtitle: Text(AppLockService.formatTimeout(_lockService.timeoutSeconds)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showTimeoutPickerDialog(context),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint, size: 22),
            title: const Text('Biometric Unlock'),
            subtitle: const Text('Use Fingerprint or Face ID for fast unlock'),
            value: _lockService.isBiometricEnabled,
            onChanged: (val) async {
              await _lockService.setBiometricEnabled(val);
              setState(() {});
            },
          ),
        ],
        SwitchListTile(
          secondary: const Icon(Icons.blur_on, size: 22),
          title: const Text('Multitasking Privacy Shield'),
          subtitle: const Text('Hides screen & balances in Android Recents / iOS App Switcher'),
          value: _lockService.isPrivacyBlurEnabled,
          onChanged: (val) async {
            await _lockService.setPrivacyBlurEnabled(val);
            setState(() {});
          },
        ),
        SwitchListTile(
          secondary: const Icon(Icons.visibility_off_outlined, size: 22),
          title: const Text('Peep Shield Quick-Hide', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Shake or place face-down to instantly mask all balances'),
          value: _peepShield.isEnabled,
          onChanged: (val) async {
            await _peepShield.setEnabled(val);
            setState(() {});
          },
        ),
        if (_peepShield.isEnabled) ...[
          SwitchListTile(
            secondary: const Icon(Icons.vibration, size: 22),
            title: const Text('Shake to Hide'),
            value: _peepShield.isShakeEnabled,
            onChanged: (val) async {
              await _peepShield.setShakeEnabled(val);
              setState(() {});
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.phone_android, size: 22),
            title: const Text('Face-Down to Hide'),
            value: _peepShield.isFaceDownEnabled,
            onChanged: (val) async {
              await _peepShield.setFaceDownEnabled(val);
              setState(() {});
            },
          ),
        ],
        ListTile(
          leading: const Icon(Icons.devices, size: 22),
          title: const Text('Active Devices'),
          subtitle: const Text('See where you are signed in and sign out remotely'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ActiveDevicesScreen()),
          ),
        ),
        ValueListenableBuilder<int>(
          valueListenable: FraudDetectionService().unacknowledgedCount,
          builder: (context, count, _) => ListTile(
            leading: const Icon(Icons.gpp_maybe_outlined, size: 22),
            title: const Text('Security Alerts'),
            subtitle: const Text('Suspicious activity detected on your account'),
            trailing: count > 0
                ? Badge(label: Text('$count'), child: const Icon(Icons.chevron_right))
                : const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SecurityAlertsScreen()),
              );
              if (mounted) setState(() {});
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.key_rounded, size: 22, color: Colors.blueAccent),
          title: const Text('E-Statement PDF Passcode Keychain', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Securely store bank DOB passcodes for 1-tap e-statement auto-unlock'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PdfPasscodeKeychainScreen()),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.verified_user_rounded, size: 22, color: Color(0xFF10B981)),
          title: const Text('Cryptographic Receipt Attestation Vault', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Offline SHA-256 receipt photo provenance & tamper-evident keychain'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _showReceiptAttestationVaultModal(context),
        ),
        ListTile(
          leading: const Icon(Icons.tune_rounded, size: 22, color: Colors.purpleAccent),
          title: const Text('Dynamic Feature Flags & Remote Config', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Live status & local testing overrides for OCR, Gemini Copilot, & Crypto Tickers'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _showFeatureFlagsModal(context),
        ),
        ListTile(
          leading: const Icon(Icons.lock_clock, size: 22, color: Colors.blue),
          title: const Text('Lock Peggy Now', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w600)),
          subtitle: const Text('Immediately trigger app lock to test or protect screen'),
          onTap: () {
            _lockService.lockNow();
          },
        ),
        const Divider(height: 24),
        SwitchListTile(
          secondary: const Icon(Icons.security, size: 22, color: Colors.amber),
          title: const Text('Biometric Step-Up Auth', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Require secondary confirmation for high-value transactions'),
          value: _stepUpService.isStepUpEnabled,
          onChanged: (val) async {
            await _stepUpService.setStepUpEnabled(val);
            setState(() {});
          },
        ),
        if (_stepUpService.isStepUpEnabled) ...[
          ListTile(
            leading: const Icon(Icons.tune, size: 22),
            title: const Text('Step-Up Threshold'),
            subtitle: Text(StepUpAuthService.formatAmount(_stepUpService.thresholdAmount)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showStepUpThresholdDialog(context),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.pin_outlined, size: 22),
            title: const Text('Passcode Fallback'),
            subtitle: const Text('Allow 6-digit PIN if biometrics fail or are unavailable'),
            value: _stepUpService.allowPinFallback,
            onChanged: (val) async {
              await _stepUpService.setAllowPinFallback(val);
              setState(() {});
            },
          ),
          ListTile(
            leading: const Icon(Icons.fingerprint, size: 22, color: Colors.green),
            title: const Text('Test Step-Up Verification', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
            subtitle: const Text('Trigger high-value challenge to test Touch ID / Face ID'),
            onTap: () async {
              final ok = await _stepUpService.promptStepUpAuthentication(
                context: context,
                amount: _stepUpService.thresholdAmount,
                actionDescription: 'Test High-Value Verification',
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Step-up verification passed!' : 'Step-up verification cancelled or failed.'),
                    backgroundColor: ok ? Colors.green : Colors.redAccent,
                  ),
                );
                setState(() {});
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.history_toggle_off, size: 22),
            title: const Text('Step-Up Audit Trail'),
            subtitle: Text('${_stepUpService.auditRecords.length} recorded verification events'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showStepUpAuditDialog(context),
          ),
        ],
      ],
    );
  }

  void _showStepUpThresholdDialog(BuildContext context) {
    final customController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Step-Up Threshold'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select the minimum transaction amount that triggers secondary biometric authorization:',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              ...StepUpAuthService.defaultThresholdPresets.map((amount) {
                final isSelected = (_stepUpService.thresholdAmount - amount).abs() < 1.0;
                return RadioListTile<double>(
                  value: amount,
                  groupValue: _stepUpService.thresholdAmount,
                  title: Text(StepUpAuthService.formatAmount(amount)),
                  selected: isSelected,
                  onChanged: (val) async {
                    if (val != null) {
                      await _stepUpService.setThresholdAmount(val);
                      Navigator.pop(ctx);
                      setState(() {});
                    }
                  },
                );
              }),
              const Divider(),
              const SizedBox(height: 6),
              const Text('Or set a custom threshold:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: customController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'e.g. 7500000',
                        isDense: true,
                        border: OutlineInputBorder(),
                        prefixText: 'Rp ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final parsed = double.tryParse(customController.text.trim());
                      if (parsed != null && parsed > 0) {
                        await _stepUpService.setThresholdAmount(parsed);
                        Navigator.pop(ctx);
                        setState(() {});
                      }
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showReceiptAttestationVaultModal(BuildContext context) {
    final attService = ReceiptAttestationService();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FutureBuilder<Map<String, dynamic>>(
          future: Future.wait([
            attService.getDeviceId(),
            attService.getAllAttestations('default_user'),
          ]).then((vals) => {
                'deviceId': vals[0] as String,
                'attestations': vals[1] as List<ReceiptAttestation>,
              }),
          builder: (ctx, snapshot) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final data = snapshot.data;
            final deviceId = data?['deviceId'] ?? 'Loading...';
            final attestations = (data?['attestations'] as List<ReceiptAttestation>?) ?? [];

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Receipt Attestation Vault',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Guaranteed offline receipt provenance',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text('Device ID', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(height: 2),
                            Text(deviceId, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                        Container(width: 1, height: 28, color: Colors.grey.shade400),
                        Column(
                          children: [
                            const Text('Key Version', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(height: 2),
                            const Text(ReceiptAttestationService.currentKeyId, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                        Container(width: 1, height: 28, color: Colors.grey.shade400),
                        Column(
                          children: [
                            const Text('Sealed Receipts', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            const SizedBox(height: 2),
                            Text('${attestations.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF10B981))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Attested Provenance Ledger',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add_photo_alternate, size: 16),
                        label: const Text('Attest Test Photo', style: TextStyle(fontSize: 12)),
                        onPressed: () async {
                          final dummyBytes = Uint8List.fromList(
                            utf8.encode('TEST_RECEIPT_STAMP_${DateTime.now().millisecondsSinceEpoch}'),
                          );
                          await attService.attestReceiptBytes(
                            imageBytes: dummyBytes,
                            fileName: 'sample_camera_${DateTime.now().millisecondsSinceEpoch}.jpg',
                          );
                          setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(child: CircularProgressIndicator())
                        : (attestations.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.shield_outlined, size: 48, color: Colors.grey.shade400),
                                    const SizedBox(height: 8),
                                    const Text('No receipts attested yet', style: TextStyle(color: Colors.grey)),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Capture or attach photos in Add Transaction to generate SHA-256 stamps.',
                                      style: TextStyle(fontSize: 11, color: Colors.grey),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                itemCount: attestations.length,
                                separatorBuilder: (_, _) => const Divider(height: 1),
                                itemBuilder: (ctx, index) {
                                  final item = attestations[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      radius: 18,
                                      backgroundColor: Color(0xFF10B981),
                                      child: Icon(Icons.receipt, color: Colors.white, size: 18),
                                    ),
                                    title: Text(
                                      item.fileName,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    subtitle: Text(
                                      'SHA-256: ${item.shortHash} • ${item.formattedFileSize}',
                                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                                    ),
                                    trailing: const Icon(Icons.chevron_right, size: 18),
                                    onTap: () {
                                      ReceiptAttestationSheet.show(
                                        context,
                                        attestation: item,
                                      );
                                    },
                                  );
                                },
                              )),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _showStepUpAuditDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final records = _stepUpService.auditRecords;
          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shield, color: Colors.amber, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Step-Up Audit Trail',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    if (records.isNotEmpty)
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                        label: const Text('Clear', style: TextStyle(color: Colors.red, fontSize: 12)),
                        onPressed: () async {
                          await _stepUpService.clearAuditLogs();
                          setModalState(() {});
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: records.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.security, size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 8),
                              Text(
                                'No high-value authorization events yet.',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: records.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final r = records[i];
                            final timeStr = DateFormat('MMM dd, yyyy HH:mm').format(r.timestamp);
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: r.isSuccess
                                    ? Colors.green.withValues(alpha: 0.15)
                                    : Colors.red.withValues(alpha: 0.15),
                                child: Icon(
                                  r.isSuccess ? Icons.check : Icons.close,
                                  color: r.isSuccess ? Colors.green : Colors.red,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                r.actionDescription,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              subtitle: Text(
                                '$timeStr • ${r.method}${r.failureReason != null ? " • ${r.failureReason}" : ""}',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                              trailing: Text(
                                StepUpAuthService.formatAmount(r.amount),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: r.isSuccess ? Colors.amber.shade800 : Colors.grey,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showTimeoutPickerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Auto-Lock Timeout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppLockService.timeoutOptions.map((seconds) {
            return RadioListTile<int>(
              value: seconds,
              groupValue: _lockService.timeoutSeconds,
              title: Text(AppLockService.formatTimeout(seconds)),
              onChanged: (val) async {
                if (val != null) {
                  await _lockService.setTimeoutSeconds(val);
                  Navigator.pop(ctx);
                  setState(() {});
                }
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }

  Widget _buildSettingSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).primaryColor),
              const SizedBox(width: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    String langCode,
    String langName,
  ) {
    final currentLocale = Localizations.localeOf(context).languageCode;
    final isSelected = currentLocale == langCode;

    return ListTile(
      title: Text(langName),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
          : Icon(Icons.radio_button_unchecked, color: Colors.grey[400]),
      onTap: isSelected
          ? null
          : () async {
              final themeProvider = Provider.of<ThemeProvider>(
                context,
                listen: false,
              );
              await themeProvider.setLocale(langCode);
            },
    );
  }

  Widget _buildThemeOption(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return ListTile(
      title: Text(l10n?.darkMode ?? 'Dark Mode'),
      trailing: Switch(
        value: isDark,
        onChanged: (value) {
          themeProvider.toggleTheme();
        },
      ),
    );
  }

  Widget _buildTimezoneOption(BuildContext context) {
    final currentLabel = TimezoneService.supportedTimezones.firstWhere(
      (element) => element['id'] == _currentTimezone,
      orElse: () => {
        'id': _currentTimezone,
        'label': '$_currentTimezone (${_isAutoTimezone ? "Auto" : "Custom"})',
      },
    )['label']!;

    return ListTile(
      title: Text(_isAutoTimezone ? 'Automatic Device Timezone' : 'Custom Timezone'),
      subtitle: Text(
        _isAutoTimezone ? 'Auto-detected: $currentLabel' : currentLabel,
        style: TextStyle(color: Colors.grey[600], fontSize: 13),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _showTimezonePickerDialog(context),
    );
  }

  void _showTimezonePickerDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Select Timezone',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Automatic Timezone'),
                      subtitle: Text('Use device clock (${TimezoneService().detectDeviceTimezone()})'),
                      value: _isAutoTimezone,
                      onChanged: (val) async {
                        final detected = TimezoneService().detectDeviceTimezone();
                        await TimezoneService().setTimezone(detected, isAuto: val);
                        setModalState(() {
                          _isAutoTimezone = val;
                          if (val) _currentTimezone = detected;
                        });
                        setState(() {
                          _isAutoTimezone = val;
                          if (val) _currentTimezone = detected;
                        });
                      },
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      child: Text(
                        'Regional & Global Timezones',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: TimezoneService.supportedTimezones.length,
                        itemBuilder: (ctx, index) {
                          final item = TimezoneService.supportedTimezones[index];
                          final id = item['id']!;
                          final label = item['label']!;
                          final region = item['region']!;
                          final isSelected = !_isAutoTimezone && _currentTimezone == id;

                          return ListTile(
                            title: Text(label),
                            subtitle: Text(region, style: const TextStyle(fontSize: 12)),
                            trailing: isSelected
                                ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
                                : null,
                            onTap: () async {
                              await TimezoneService().setTimezone(id, isAuto: false);
                              setModalState(() {
                                _isAutoTimezone = false;
                                _currentTimezone = id;
                              });
                              setState(() {
                                _isAutoTimezone = false;
                                _currentTimezone = id;
                              });
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCurrencyOption(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    const currencies = ['IDR', 'USD', 'EUR', 'SGD', 'MYR', 'JPY'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: DropdownButtonFormField<String>(
        value: themeProvider.currency,
        decoration: InputDecoration(
          labelText: l10n?.currencyLabel ?? 'Currency',
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        items: currencies
            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
            .toList(),
        onChanged: (v) {
          if (v != null) {
            Provider.of<ThemeProvider>(context, listen: false).setCurrency(v);
          }
        },
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? Colors.red : Theme.of(context).primaryColor,
      ),
      title: Text(
        title,
        style: TextStyle(color: isDestructive ? Colors.red : null),
      ),
      subtitle: Text(subtitle),
      onTap: onTap,
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 16),
    );
  }

  static const List<_PresetAvatarOption> _presetAvatars = [
    _PresetAvatarOption('avatar_robot', Icons.smart_toy, Color(0xFF3F51B5)),
    _PresetAvatarOption('avatar_rocket', Icons.rocket_launch, Color(0xFFE64A19)),
    _PresetAvatarOption('avatar_pet', Icons.pets, Color(0xFF00897B)),
    _PresetAvatarOption('avatar_star', Icons.auto_awesome, Color(0xFFF57F17)),
    _PresetAvatarOption('avatar_gem', Icons.diamond, Color(0xFF1976D2)),
    _PresetAvatarOption('avatar_bolt', Icons.bolt, Color(0xFF8E24AA)),
    _PresetAvatarOption('avatar_music', Icons.headphones, Color(0xFFD81B60)),
    _PresetAvatarOption('avatar_coffee', Icons.coffee, Color(0xFF6D4C41)),
  ];

  void _showEditProfileDialog(BuildContext context, String currentName, String? currentAvatar) {
    final nameController = TextEditingController(text: currentName);
    final urlController = TextEditingController(
      text: (currentAvatar != null && currentAvatar.startsWith('http')) ? currentAvatar : '',
    );
    String? selectedAvatar = currentAvatar ?? _presetAvatars.first.id;
    bool isCommitted = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDirty = !isCommitted && (
              nameController.text.trim() != currentName ||
              (selectedAvatar != currentAvatar && selectedAvatar != null));
          return FormDiscardScope(
            isDirty: isDirty,
            title: 'Discard Profile Changes?',
            message: 'You have uncommitted profile changes. Leaving will discard your new name and avatar.',
            child: Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _UserAvatar(
                          radius: 28,
                          avatarUrl: selectedAvatar,
                          fallbackName: nameController.text.isNotEmpty ? nameController.text : 'User',
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Edit Profile',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Update your avatar and display name',
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Close',
                          onPressed: () => Navigator.maybePop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Display Name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Choose Avatar',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: _presetAvatars.map((opt) {
                        final isSelected = selectedAvatar == opt.id;
                        return GestureDetector(
                          onTap: () {
                            setSheetState(() {
                              selectedAvatar = opt.id;
                              urlController.clear();
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor: opt.color,
                              child: Icon(opt.icon, size: 20, color: Colors.white),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: urlController,
                      decoration: InputDecoration(
                        labelText: 'Or Image URL (optional)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.link),
                      ),
                      onChanged: (val) {
                        setSheetState(() {
                          if (val.trim().isNotEmpty) {
                            selectedAvatar = val.trim();
                          } else {
                            selectedAvatar = _presetAvatars.first.id;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) return;
                          isCommitted = true;
                          Navigator.pop(ctx);
                          try {
                            await _authService.updateProfile(
                              displayName: name,
                              avatarUrl: selectedAvatar,
                            );
                            if (mounted) {
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Profile updated successfully')),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error updating profile: $e')),
                              );
                            }
                          }
                        },
                        child: const Text('Save Profile'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showExportCsvDialog(BuildContext context) {
    final txService = TransactionService();
    bool currentMonthOnly = false;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setState) {
            final now = DateTime.now();
            final transactions = currentMonthOnly
                ? txService.getMonthTransactions(now)
                : txService.getAllTransactions();
            final csvData = txService.exportToCsv(
              month: currentMonthOnly ? now : null,
            );

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.file_download_outlined, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Export CSV Report'),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Export your financial transactions as CSV data for spreadsheets or record keeping.',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    RadioListTile<bool>(
                      title: const Text('All Transactions'),
                      subtitle: Text('${txService.getAllTransactions().length} records'),
                      value: false,
                      groupValue: currentMonthOnly,
                      onChanged: (val) => setState(() => currentMonthOnly = val ?? false),
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<bool>(
                      title: const Text('Current Month Only'),
                      subtitle: Text(
                        '${txService.getMonthTransactions(now).length} records (${now.year}-${now.month.toString().padLeft(2, '0')})',
                      ),
                      value: true,
                      groupValue: currentMonthOnly,
                      onChanged: (val) => setState(() => currentMonthOnly = val ?? true),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Preview (${transactions.length} items)',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              Text(
                                '${csvData.length} chars',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            csvData.split('\n').take(3).join('\n') +
                                (csvData.split('\n').length > 3 ? '\n...' : ''),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Close'),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy CSV'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: csvData));
                    Navigator.pop(dialogCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Copied ${transactions.length} transactions in CSV format!'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showFeatureFlagsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final ffService = FeatureFlagService();

            final flagDefinitions = [
              {
                'key': FeatureFlagKeys.ocrReceiptParsing,
                'title': 'OCR Receipt Parsing & Itemizer',
                'desc': 'Camera receipt photo OCR, merchant & amount heuristic extraction',
                'icon': Icons.document_scanner_rounded,
                'color': Colors.purpleAccent,
              },
              {
                'key': FeatureFlagKeys.geminiCopilot,
                'title': 'Gemini Conversational AI Copilot',
                'desc': 'Gemini 2.0 financial advisor, diagnostics & NL transaction drafting',
                'icon': Icons.auto_awesome_rounded,
                'color': Colors.blueAccent,
              },
              {
                'key': FeatureFlagKeys.liveCryptoTickers,
                'title': 'Live Crypto & Commodity Tickers',
                'desc': 'Streaming BTC/ETH crypto prices & daily commodity staples ticker card',
                'icon': Icons.currency_bitcoin_rounded,
                'color': Colors.amberAccent,
              },
              {
                'key': FeatureFlagKeys.smartAffordabilitySim,
                'title': 'Smart Affordability Simulator',
                'desc': 'Forward-looking safe-to-spend ledger simulation engine',
                'icon': Icons.speed_rounded,
                'color': Colors.tealAccent,
              },
              {
                'key': FeatureFlagKeys.qrisDynamicDebtMin,
                'title': 'Dynamic QRIS 2.0 & Debt Minimizer',
                'desc': 'Bipartite graph greedy debt minimization for group bill splitting',
                'icon': Icons.qr_code_2_rounded,
                'color': Colors.indigoAccent,
              },
            ];

            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E2D) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.82,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.purple.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.tune_rounded, color: Colors.purpleAccent, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Remote Config Hub',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Dynamic Feature Flags & Instant Gating',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded),
                        tooltip: 'Sync from Remote Gateway',
                        onPressed: () async {
                          final ok = await ffService.fetchRemoteConfig();
                          setModalState(() {});
                          setState(() {});
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'Remote configs synchronized from server!'
                                    : 'Using offline cached feature flags.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : Colors.purple.shade50.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.purple.withOpacity(0.2)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Colors.purpleAccent),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Toggling local switches overrides server settings immediately for developer testing without modifying cloud state.',
                            style: TextStyle(fontSize: 11, height: 1.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: flagDefinitions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, index) {
                        final item = flagDefinitions[index];
                        final key = item['key'] as String;
                        final title = item['title'] as String;
                        final desc = item['desc'] as String;
                        final icon = item['icon'] as IconData;
                        final color = item['color'] as Color;

                        final isEnabled = ffService.isFeatureEnabled(key);
                        final isOverridden = ffService.hasLocalOverride(key);

                        return SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          secondary: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, color: color, size: 20),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ),
                              if (isOverridden) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.amber.withOpacity(0.4)),
                                  ),
                                  child: const Text(
                                    'OVERRIDE',
                                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(desc, style: const TextStyle(fontSize: 11)),
                              const SizedBox(height: 2),
                              Text(
                                'Key: $key • Status: ${isEnabled ? "ACTIVE" : "GATED"}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontFamily: 'monospace',
                                  color: isEnabled ? Colors.green : Colors.redAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          value: isEnabled,
                          onChanged: (val) async {
                            await ffService.setLocalOverride(key, val);
                            setModalState(() {});
                            setState(() {});
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.restore_rounded, size: 16),
                          label: const Text('Reset Overrides'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            await ffService.clearAllOverrides();
                            setModalState(() {});
                            setState(() {});
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('All local overrides cleared. Restored server configs.')),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)?.signOut ?? 'Sign Out'),
        content: Text(
          AppLocalizations.of(context)?.signOutConfirm ?? 'Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)?.cancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)?.signOut ?? 'Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await _authService.signOut();
        if (mounted) {
          // ignore: use_build_context_synchronously
          Navigator.of(context).pushReplacementNamed('/auth');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
        }
      }
    }
  }
}

class _PresetAvatarOption {
  final String id;
  final IconData icon;
  final Color color;

  const _PresetAvatarOption(this.id, this.icon, this.color);
}

class _UserAvatar extends StatelessWidget {
  final double radius;
  final String? avatarUrl;
  final String fallbackName;

  const _UserAvatar({
    required this.radius,
    this.avatarUrl,
    required this.fallbackName,
  });

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.startsWith('http')) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(avatarUrl!),
        backgroundColor: Colors.grey[200],
      );
    }

    final preset = _SettingsScreenState._presetAvatars.where((p) => p.id == avatarUrl).firstOrNull;
    if (preset != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: preset.color,
        child: Icon(preset.icon, size: radius * 1.1, color: Colors.white),
      );
    }

    if (fallbackName.trim().isNotEmpty) {
      final initial = fallbackName.trim()[0].toUpperCase();
      return CircleAvatar(
        radius: radius,
        backgroundColor: Theme.of(context).primaryColor,
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: radius * 0.9,
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey[300],
      child: Icon(Icons.person, size: radius * 1.1, color: Colors.grey[700]),
    );
  }
}