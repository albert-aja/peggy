import 'package:flutter/material.dart';
import 'package:peggy/data/models/home_widget_snapshot.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/models/deep_link_action.dart';
import 'package:peggy/domain/services/deep_link_service.dart';
import 'package:peggy/domain/services/home_widget_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';

class HomeScreenWidgetHubScreen extends StatefulWidget {
  const HomeScreenWidgetHubScreen({super.key});

  @override
  State<HomeScreenWidgetHubScreen> createState() => _HomeScreenWidgetHubScreenState();
}

class _HomeScreenWidgetHubScreenState extends State<HomeScreenWidgetHubScreen>
    with SingleTickerProviderStateMixin {
  final HomeWidgetService _widgetService = HomeWidgetService();
  final PocketService _pocketService = PocketService();

  late TabController _guideTabController;
  bool _isSyncing = false;
  bool _isPinning = false;
  WidgetLayoutSize _selectedLayout = WidgetLayoutSize.medium4x2;
  WidgetThemeStyle _selectedTheme = WidgetThemeStyle.darkEmerald;
  bool _privacyMasked = false;
  String? _selectedPocketId;
  bool _showSafeToSpend = true;
  bool _showTodayExpense = true;

  @override
  void initState() {
    super.initState();
    _guideTabController = TabController(length: 2, vsync: this);
    _loadState();
  }

  @override
  void dispose() {
    _guideTabController.dispose();
    super.dispose();
  }

  void _loadState() {
    final currentConfig = _widgetService.configNotifier.value;
    final currentSnapshot = _widgetService.snapshotNotifier.value;

    _selectedLayout = currentConfig.layoutSize;
    _selectedTheme = currentConfig.themeStyle;
    _privacyMasked = currentSnapshot?.isPrivacyMasked ?? currentConfig.isPrivacyMaskDefault;
    _selectedPocketId = currentConfig.pocketFilterId;
    _showSafeToSpend = currentConfig.showSafeToSpend;
    _showTodayExpense = currentConfig.showTodayExpense;
  }

  Future<void> _handleManualSync() async {
    setState(() => _isSyncing = true);
    try {
      await _widgetService.syncWidget(forcePrivacyMask: _privacyMasked);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Home screen widget data successfully synced!'),
              ],
            ),
            backgroundColor: Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _handleSaveConfig() async {
    String pocketName = 'All Pockets';
    if (_selectedPocketId != null) {
      final p = _pocketService.getPocketById(_selectedPocketId!);
      if (p != null) pocketName = p.name;
    }

    final newConfig = HomeWidgetConfiguration(
      pocketFilterId: _selectedPocketId,
      pocketFilterName: pocketName,
      isPrivacyMaskDefault: _privacyMasked,
      themeStyle: _selectedTheme,
      showSafeToSpend: _showSafeToSpend,
      showTodayExpense: _showTodayExpense,
      layoutSize: _selectedLayout,
    );

    await _widgetService.saveConfiguration(newConfig);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Widget preferences updated & synced.'),
          backgroundColor: Color(0xFF047857),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _handleTogglePrivacy() async {
    setState(() {
      _privacyMasked = !_privacyMasked;
    });
    await _widgetService.syncWidget(forcePrivacyMask: _privacyMasked);
  }

  Future<void> _handlePinToHomeScreen() async {
    setState(() => _isPinning = true);
    try {
      final success = await _widgetService.requestPinWidget();
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pin request sent! Check your launcher home screen.'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        } else {
          _showManualPinDialog();
        }
      }
    } finally {
      if (mounted) setState(() => _isPinning = false);
    }
  }

  void _showManualPinDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.widgets, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text('Add Widget Manually'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your Android launcher prefers adding widgets manually:'),
            SizedBox(height: 12),
            Text('1. Go to your phone\'s Home Screen.'),
            Text('2. Long-press on an empty area.'),
            Text('3. Tap "Widgets".'),
            Text('4. Scroll to "Peggy" and drag the widget to your screen.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _testShortcutAction(String uriString) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Testing shortcut: $uriString'),
        duration: const Duration(seconds: 1),
      ),
    );
    DeepLinkService().handleUriString(uriString, context: context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Screen Widgets'),
        actions: [
          IconButton(
            tooltip: 'Sync Data to Widget',
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.sync),
            onPressed: _isSyncing ? null : _handleManualSync,
          ),
        ],
      ),
      body: ValueListenableBuilder<HomeWidgetSnapshot?>(
        valueListenable: _widgetService.snapshotNotifier,
        builder: (context, snapshot, _) {
          final liveSnapshot = snapshot ?? HomeWidgetSnapshot.mock(isMasked: _privacyMasked);

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Hero overview banner
              _buildHeroHeader(liveSnapshot),
              const SizedBox(height: 20),

              // Layout Selector (2x1, 4x2, 4x1)
              _buildLayoutSelector(),
              const SizedBox(height: 16),

              // Phone Home Screen Live Interactive Simulator
              _buildPhoneScreenSimulator(liveSnapshot),
              const SizedBox(height: 24),

              // Widget Customization & Settings Card
              _buildCustomizationCard(),
              const SizedBox(height: 24),

              // OS Home Screen Pinning Action Card
              _buildPinningCard(),
              const SizedBox(height: 24),

              // Step-by-Step Installation Guides (Android & iOS)
              _buildInstallationGuide(),
              const SizedBox(height: 24),

              // Deep Link Action Architecture Diagnostics
              _buildDeepLinkDiagnosticCard(),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(HomeWidgetSnapshot snapshot) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.widgets, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'P4 — Home Screen Widgets',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Glanceable balance, safe-to-spend & 1-tap shortcuts',
                      style: TextStyle(color: Color(0xFFA7F3D0), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt, color: Color(0xFF34D399), size: 16),
                const SizedBox(width: 6),
                Text(
                  'Synced: ${snapshot.displayBalance}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                Text(
                  'Last updated: ${snapshot.relativeLastUpdated}',
                  style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLayoutSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Widget Format',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: WidgetLayoutSize.values.map((size) {
            final isSelected = _selectedLayout == size;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() => _selectedLayout = size);
                  _handleSaveConfig();
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF047857) : Colors.grey.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF10B981) : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        size == WidgetLayoutSize.small2x1
                            ? Icons.crop_16_9
                            : (size == WidgetLayoutSize.medium4x2
                                ? Icons.view_quilt
                                : Icons.view_headline),
                        size: 20,
                        color: isSelected ? Colors.white : Colors.grey[400],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        size == WidgetLayoutSize.small2x1
                            ? 'Compact (2x1)'
                            : (size == WidgetLayoutSize.medium4x2 ? 'Card (4x2)' : 'Bar (4x1)'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.white : Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Realistic interactive home screen simulator
  Widget _buildPhoneScreenSimulator(HomeWidgetSnapshot snapshot) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.3), width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Simulated Phone Status Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                const Text(
                  '09:41',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Icon(Icons.wifi, color: Colors.white.withOpacity(0.8), size: 14),
                const SizedBox(width: 6),
                Icon(Icons.signal_cellular_4_bar, color: Colors.white.withOpacity(0.8), size: 14),
                const SizedBox(width: 6),
                Icon(Icons.battery_full, color: Colors.white.withOpacity(0.8), size: 14),
              ],
            ),
          ),

          // Home Screen Wallpaper canvas with interactive widget inside
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.2),
                radius: 1.2,
                colors: [
                  const Color(0xFF1E293B),
                  const Color(0xFF090D16),
                ],
              ),
            ),
            child: Column(
              children: [
                // Render chosen widget size
                _buildLiveWidgetPreview(snapshot),
                const SizedBox(height: 20),

                // Simulated Launcher App Icons Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSimulatedAppIcon(Icons.phone, 'Phone', Colors.green),
                    _buildSimulatedAppIcon(Icons.chat_bubble, 'Messages', Colors.blue),
                    _buildSimulatedAppIcon(Icons.language, 'Browser', Colors.orange),
                    _buildSimulatedAppIcon(Icons.camera_alt, 'Camera', Colors.pink),
                  ],
                ),
              ],
            ),
          ),

          // Phone Home Bar
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(
              width: 100,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveWidgetPreview(HomeWidgetSnapshot snapshot) {
    switch (_selectedLayout) {
      case WidgetLayoutSize.small2x1:
        return _buildSmallWidgetCard(snapshot);
      case WidgetLayoutSize.medium4x2:
        return _buildMediumWidgetCard(snapshot);
      case WidgetLayoutSize.bar4x1:
        return _buildBarWidgetCard(snapshot);
    }
  }

  /// 4x2 Medium Full Financial Card
  Widget _buildMediumWidgetCard(HomeWidgetSnapshot snapshot) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(_selectedTheme.backgroundGradientStart),
            Color(_selectedTheme.backgroundGradientEnd),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Color(_selectedTheme.accentColor).withOpacity(0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(_selectedTheme.accentColor).withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Widget Header: Peggy Brand, Pocket, Timestamp & Privacy Toggle
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Color(_selectedTheme.accentColor).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Peggy',
                  style: TextStyle(
                    color: Color(_selectedTheme.accentColor),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '• ${snapshot.primaryPocketName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                ),
              ),
              Text(
                snapshot.relativeLastUpdated,
                style: TextStyle(
                  color: Color(_selectedTheme.accentColor).withOpacity(0.8),
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: _handleTogglePrivacy,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _privacyMasked ? Icons.visibility_off : Icons.visibility,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _privacyMasked ? 'Masked' : 'Hide',
                        style: const TextStyle(color: Colors.white, fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Glanceable Balance
          const Text(
            'TOTAL LIQUID BALANCE',
            style: TextStyle(
              color: Color(0xFFA7F3D0),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _privacyMasked ? snapshot.maskedBalance : snapshot.formattedBalance,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          if (_showSafeToSpend || _showTodayExpense) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (_showSafeToSpend)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Safe-to-Spend',
                          style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                        ),
                        Text(
                          _privacyMasked
                              ? '${snapshot.currencyCode == "IDR" ? "Rp" : "\$"} ••••••'
                              : snapshot.formattedSafeToSpend,
                          style: TextStyle(
                            color: Color(_selectedTheme.accentColor),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_showTodayExpense)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Today\'s Spend',
                          style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                        ),
                        Text(
                          _privacyMasked
                              ? '${snapshot.currencyCode == "IDR" ? "Rp" : "\$"} ••••••'
                              : snapshot.formattedTodayExpense,
                          style: const TextStyle(
                            color: Color(0xFFF87171),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],

          const SizedBox(height: 14),

          // 1-Tap Quick Shortcut Buttons Row
          Row(
            children: [
              Expanded(
                child: _buildWidgetActionButton(
                  label: '+ Expense',
                  color: const Color(0xFFEF4444),
                  uri: 'peggy://transaction/new?type=expense',
                  icon: Icons.remove_circle_outline,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildWidgetActionButton(
                  label: '+ Income',
                  color: Color(_selectedTheme.accentColor),
                  uri: 'peggy://transaction/new?type=income',
                  icon: Icons.add_circle_outline,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildWidgetActionButton(
                  label: 'Scan QR',
                  color: const Color(0xFF3B82F6),
                  uri: 'peggy://pay',
                  icon: Icons.qr_code_scanner,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 2x1 Compact Balance Card
  Widget _buildSmallWidgetCard(HomeWidgetSnapshot snapshot) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(_selectedTheme.backgroundGradientStart),
            Color(_selectedTheme.backgroundGradientEnd),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Color(_selectedTheme.accentColor).withOpacity(0.6),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Peggy Balance',
                style: TextStyle(
                  color: Color(_selectedTheme.accentColor),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: _handleTogglePrivacy,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(
                    _privacyMasked ? Icons.visibility_off : Icons.visibility,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            snapshot.primaryPocketName,
            style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
          ),
          const SizedBox(height: 6),
          Text(
            _privacyMasked ? snapshot.maskedBalance : snapshot.formattedBalance,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              GestureDetector(
                onTap: () => _testShortcutAction('peggy://transaction/new?type=expense'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '+ Add',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                snapshot.relativeLastUpdated,
                style: TextStyle(
                  color: Color(_selectedTheme.accentColor).withOpacity(0.8),
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 4x1 Minimalist Action Bar
  Widget _buildBarWidgetCard(HomeWidgetSnapshot snapshot) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Color(_selectedTheme.accentColor).withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Peggy Quick-Bar',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 9),
              ),
              Text(
                _privacyMasked ? snapshot.maskedBalance : snapshot.formattedBalance,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const Spacer(),
          _buildMiniBarButton(
            label: '+ Expense',
            icon: Icons.remove,
            color: const Color(0xFFEF4444),
            uri: 'peggy://transaction/new?type=expense',
          ),
          const SizedBox(width: 6),
          _buildMiniBarButton(
            label: '+ Income',
            icon: Icons.add,
            color: const Color(0xFF10B981),
            uri: 'peggy://transaction/new?type=income',
          ),
          const SizedBox(width: 6),
          _buildMiniBarButton(
            label: 'QRIS',
            icon: Icons.qr_code,
            color: const Color(0xFF3B82F6),
            uri: 'peggy://pay',
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetActionButton({
    required String label,
    required Color color,
    required String uri,
    required IconData icon,
  }) {
    return GestureDetector(
      onTap: () => _testShortcutAction(uri),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.7)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniBarButton({
    required String label,
    required IconData icon,
    required Color color,
    required String uri,
  }) {
    return GestureDetector(
      onTap: () => _testShortcutAction(uri),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.25),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimulatedAppIcon(IconData icon, String label, Color color) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildCustomizationCard() {
    final pockets = _pocketService.getAll();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
            children: [
              Icon(Icons.tune, color: Color(0xFF10B981)),
              SizedBox(width: 8),
              Text(
                'Widget Preferences & Styling',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Theme Selector
          const Text('Widget Color Theme', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: WidgetThemeStyle.values.map((theme) {
                final isSelected = _selectedTheme == theme;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedTheme = theme);
                    _handleSaveConfig();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Color(theme.backgroundGradientStart),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? Color(theme.accentColor) : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 5,
                          backgroundColor: Color(theme.accentColor),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          theme.displayName,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 28),

          // Pocket Filter
          const Text('Pocket Filter', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text(
            'Choose whether to display total consolidated balance or a specific pocket',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: _selectedPocketId,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All Pockets (Consolidated)'),
              ),
              ...pockets.map((p) => DropdownMenuItem<String?>(
                    value: p.id,
                    child: Text('${p.name} (${p.currency})'),
                  )),
            ],
            onChanged: (val) {
              setState(() => _selectedPocketId = val);
              _handleSaveConfig();
            },
          ),
          const Divider(height: 28),

          // Toggles
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mask Balance by Default (Privacy Mode)'),
            subtitle: const Text('Shows "Rp ••••••••" to prevent shoulder surfing on home screen'),
            value: _privacyMasked,
            activeThumbColor: const Color(0xFF10B981),
            onChanged: (val) {
              setState(() => _privacyMasked = val);
              _handleTogglePrivacy();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show Safe-to-Spend Metric'),
            subtitle: const Text('Calculates real-time unallocated liquid cash buffer'),
            value: _showSafeToSpend,
            activeThumbColor: const Color(0xFF10B981),
            onChanged: (val) {
              setState(() => _showSafeToSpend = val);
              _handleSaveConfig();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show Today\'s Spend Metric'),
            subtitle: const Text('Real-time accumulator of expenses logged today'),
            value: _showTodayExpense,
            activeThumbColor: const Color(0xFF10B981),
            onChanged: (val) {
              setState(() => _showTodayExpense = val);
              _handleSaveConfig();
            },
          ),
        ],
      ),
    ),
  );
}

  Widget _buildPinningCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.push_pin, color: Color(0xFF10B981), size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pin to Android Home Screen',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    Text(
                      'Automated 1-tap launcher shortcut placement',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isPinning ? null : _handlePinToHomeScreen,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF047857),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: _isPinning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.add_to_home_screen),
              label: const Text('Pin Glanceable Widget Now'),
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildInstallationGuide() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
            'Installation Guide by Platform',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TabBar(
            controller: _guideTabController,
            labelColor: const Color(0xFF10B981),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFF10B981),
            tabs: const [
              Tab(text: 'Android (AppWidget)'),
              Tab(text: 'iOS (WidgetKit)'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 170,
            child: TabBarView(
              controller: _guideTabController,
              children: [
                _buildGuideSteps([
                  'Touch & hold any empty spot on your Android home screen.',
                  'Tap the "Widgets" icon from the menu that appears.',
                  'Scroll down the list and find "Peggy".',
                  'Drag either "Glanceable Balance (4x2)" or "Compact Balance (2x1)" to your screen.',
                  'Tap the widget anytime to launch Peggy or tap "+ Expense" for instant logging.',
                ]),
                _buildGuideSteps([
                  'From your iPhone Home Screen, touch & hold until apps jiggle.',
                  'Tap the "+" button in the upper left corner.',
                  'Search or scroll down to select "Peggy".',
                  'Swipe between Small (2x1) or Medium (4x2) widget cards.',
                  'Tap "Add Widget" and place it wherever you want!',
                ]),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildGuideSteps(List<String> steps) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: steps.length,
      itemBuilder: (ctx, idx) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF047857),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${idx + 1}',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  steps[idx],
                  style: const TextStyle(fontSize: 12, height: 1.3),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeepLinkDiagnosticCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
            children: [
              Icon(Icons.link, color: Color(0xFF3B82F6)),
              SizedBox(width: 8),
              Text(
                'Widget Deep Link Intent Routing',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'The home screen widget triggers instant OS-level PendingIntents that route into DeepLinkService without cold start delay:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          _buildIntentRow(
            action: '+ Expense Shortcut',
            uri: 'peggy://transaction/new?type=expense',
            color: Colors.red,
          ),
          _buildIntentRow(
            action: '+ Income Shortcut',
            uri: 'peggy://transaction/new?type=income',
            color: Colors.green,
          ),
          _buildIntentRow(
            action: 'Scan QRIS Shortcut',
            uri: 'peggy://pay',
            color: Colors.blue,
          ),
          _buildIntentRow(
            action: 'Widget Body Tap',
            uri: 'peggy://home',
            color: Colors.purple,
          ),
        ],
      ),
    ),
  );
}

  Widget _buildIntentRow({
    required String action,
    required String uri,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          CircleAvatar(radius: 4, backgroundColor: color),
          const SizedBox(width: 8),
          Text(action, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          const Spacer(),
          GestureDetector(
            onTap: () => _testShortcutAction(uri),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                uri,
                style: const TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: Color(0xFF38BDF8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
