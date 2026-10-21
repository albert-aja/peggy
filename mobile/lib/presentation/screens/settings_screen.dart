import 'package:flutter/material.dart';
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
import 'package:peggy/presentation/screens/shared_wallet_hub_screen.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/app_lock_service.dart';
import 'package:peggy/domain/services/auth_service.dart';
import 'package:peggy/presentation/screens/estatement_import_screen.dart';
import 'package:peggy/presentation/screens/support_center_screen.dart';
import 'package:peggy/presentation/screens/email_digest_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SupabaseAuthService _authService = SupabaseAuthService();
  final AppLockService _lockService = AppLockService();
  final AuthService _localAuthService = AuthService();

  @override
  void initState() {
    super.initState();
    _lockService.initialize().then((_) {
      if (mounted) setState(() {});
    });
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
        title: Text(l10n?.settingsTitle ?? 'Settings'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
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
                  Text(
                    displayName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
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
            const SizedBox(height: 16),
            // Features & Management
            _buildSettingSection(
              title: 'Data & Management',
              icon: Icons.dashboard_outlined,
              children: [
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
                  title: l10n?.exportReportsCsv ?? 'Export Reports (CSV)',
                  subtitle: l10n?.exportReportsCsvDesc ?? 'Download or copy transaction records in CSV format',
                  onTap: () => _showExportCsvDialog(context),
                ),
                _buildSettingTile(
                  icon: Icons.receipt_long,
                  title: 'Import E-Statement / Mutasi',
                  subtitle: 'Upload CSV/TXT or paste mutasi text from BCA, Mandiri, BRI, etc.',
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
              ],
            ),
            const Divider(height: 1),
            // Security & Privacy Section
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
        ListTile(
          leading: const Icon(Icons.lock_clock, size: 22, color: Colors.blue),
          title: const Text('Lock Peggy Now', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w600)),
          subtitle: const Text('Immediately trigger app lock to test or protect screen'),
          onTap: () {
            _lockService.lockNow();
          },
        ),
      ],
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
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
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
                    Column(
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

