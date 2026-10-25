import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';
import 'package:peggy/domain/aquascape/models/financial_echo_model.dart';
import 'package:peggy/domain/aquascape/services/aquascape_storage.dart';
import 'package:peggy/domain/aquascape/services/creature_catalogue.dart';
import 'package:peggy/domain/aquascape/services/financial_visual_mapper.dart';
import 'package:peggy/presentation/game/aquascape/aquascape_game.dart';
import 'package:peggy/presentation/game/aquascape/components/continuous_ocean_background.dart';
import 'package:peggy/presentation/game/aquascape/renderers/creature_sprite_painter.dart';
import 'package:peggy/domain/aquascape/creatures/creature_registry.dart';
import 'package:peggy/presentation/screens/aquascape/aquascape_shop_sheet.dart';
import 'package:peggy/presentation/screens/aquascape/creature_inspector_sheet.dart';
import 'package:peggy/presentation/screens/aquascape/financial_echo_sheet.dart';
import 'package:peggy/presentation/screens/achievements_screen.dart';
import 'package:peggy/presentation/widgets/aquascape_canvas.dart';

class AquascapeMainScreen extends StatefulWidget {
  final VoidCallback onOpenDlcManager;

  const AquascapeMainScreen({super.key, required this.onOpenDlcManager});

  @override
  State<AquascapeMainScreen> createState() => _AquascapeMainScreenState();
}

class _AquascapeMainScreenState extends State<AquascapeMainScreen> with SingleTickerProviderStateMixin {
  late AquascapeGame _game;
  late FinancialEchoState _financialState;
  TimeOfDayMode _timeMode = TimeOfDayMode.autoRealTime;

  Offset _previousScaleFocalPoint = Offset.zero;
  double _previousScale = 1.0;

  EcoLayerType _activeZone = EcoLayerType.surface;
  bool _isHudVisible = true;
  bool _isAutoYieldOn = true;
  bool _showCollectionShelf = true;

  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _financialState = FinancialVisualMapper.computeVisualState();

    _game = AquascapeGame(
      onCreatureTapped: _handleCreatureTapped,
    );

    _game.setFinancialFlowMultiplier(_financialState.flowScore);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _handleCreatureTapped(AquascapeCreatureItem item) {
    CreatureInspectorSheet.show(
      context,
      item,
      onFeed: () {
        _game.refreshInhabitants();
      },
    );
  }

  void _selectZone(EcoLayerType zone) {
    setState(() {
      _activeZone = zone;
    });
    _game.scrollToZone(zone);
  }

  void _cycleTimeOfDay() {
    setState(() {
      switch (_timeMode) {
        case TimeOfDayMode.autoRealTime:
          _timeMode = TimeOfDayMode.day;
          break;
        case TimeOfDayMode.day:
          _timeMode = TimeOfDayMode.sunset;
          break;
        case TimeOfDayMode.sunset:
          _timeMode = TimeOfDayMode.night;
          break;
        case TimeOfDayMode.night:
          _timeMode = TimeOfDayMode.autoRealTime;
          break;
      }
      _game.setTimeMode(_timeMode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF040C18),
      body: Stack(
        children: [
          // 1. Interactive Ocean Game Canvas
          GestureDetector(
            onScaleStart: (details) {
              _previousScaleFocalPoint = details.focalPoint;
              _previousScale = 1.0;
            },
            onScaleUpdate: (details) {
              final delta = details.focalPoint - _previousScaleFocalPoint;
              _previousScaleFocalPoint = details.focalPoint;

              _game.panCamera(Vector2(delta.dx, delta.dy));

              if (details.scale != 1.0) {
                final zoomFactor = 1.0 + (details.scale - _previousScale) * 0.5;
                _game.zoomCamera(zoomFactor);
                _previousScale = details.scale;
              }
            },
            child: AquascapeCanvas(game: _game),
          ),

          // 2. In-World Floating Zone Health Card (Left side)
          if (_isHudVisible)
            Positioned(
              left: 14,
              top: MediaQuery.of(context).padding.top + 125,
              child: _buildInWorldZoneCard(),
            ),

          // 3. Floating Left Sidebar (Daily, Quests, Collection, etc.)
          if (_isHudVisible)
            Positioned(
              left: 12,
              top: MediaQuery.of(context).padding.top + 330,
              child: _buildLeftSidebar(),
            ),

          // 4. Floating Right Sidebar (Yield, Auto, Camera, Expand)
          Positioned(
            right: 12,
            top: MediaQuery.of(context).padding.top + 125,
            child: _buildRightSidebar(),
          ),

          // 5. Top Game HUD (Header + Zone Selector Tabs)
          if (_isHudVisible)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildTopHud(),
            ),

          // 6. Bottom Dock & Collection Drawer
          if (_isHudVisible)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomInterface(),
            ),
        ],
      ),
    );
  }

  // =========================================================================
  // TOP HUD (Profile, Currencies, Zone Tabs)
  // =========================================================================
  Widget _buildTopHud() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF030A14).withValues(alpha: 0.95),
            const Color(0xFF030A14).withValues(alpha: 0.75),
            Colors.transparent,
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Bar: Avatar, Currencies, Mail, Menu
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  // Back & Profile Avatar
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D1E36),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 14),
                        ),
                        const SizedBox(width: 8),
                        _buildProfileAvatar(),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Currencies (Coins, Gems, Pearls)
                  _buildCurrencyPill(
                    icon: Icons.monetization_on,
                    iconColor: const Color(0xFFFFD54F),
                    value: '12.45M',
                  ),
                  const SizedBox(width: 6),
                  _buildCurrencyPill(
                    icon: Icons.diamond,
                    iconColor: const Color(0xFFCE93D8),
                    value: '8,250',
                  ),
                  const SizedBox(width: 6),
                  _buildCurrencyPill(
                    icon: Icons.circle,
                    iconColor: const Color(0xFFE0F7FA),
                    value: '${AquascapeStorage().pearls > 0 ? AquascapeStorage().pearls : 4860}',
                  ),

                  const SizedBox(width: 8),

                  // Mail Inbox Icon
                  _buildHeaderIconButton(
                    icon: Icons.mail_outline,
                    hasPip: true,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          duration: Duration(milliseconds: 1000),
                          content: Text('Ecosystem Mail: Ocean currents brought 50 bonus pearls!'),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),

                  // Menu Icon
                  _buildHeaderIconButton(
                    icon: Icons.menu,
                    hasPip: false,
                    onTap: _cycleTimeOfDay,
                  ),
                ],
              ),
            ),

            // Zone Depth Tabs (Surface, Coral Reef, Exotic, Deep)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
              child: Row(
                children: [
                  const Icon(Icons.chevron_left, color: Colors.white38, size: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildZoneTab(
                            zone: EcoLayerType.surface,
                            title: 'Surface Zone',
                            subtitle: '85% Cash Flow',
                            icon: Icons.wb_sunny_rounded,
                            iconColor: const Color(0xFFFFD54F),
                            isSmile: true,
                          ),
                          const SizedBox(width: 8),
                          _buildZoneTab(
                            zone: EcoLayerType.coralReef,
                            title: 'Coral Reef',
                            subtitle: '92% Stability',
                            icon: Icons.spa_rounded,
                            iconColor: const Color(0xFFFF80AB),
                            isSmile: true,
                          ),
                          const SizedBox(width: 8),
                          _buildZoneTab(
                            zone: EcoLayerType.twilight,
                            title: 'Exotic Zone',
                            subtitle: '68% Optimization',
                            icon: Icons.water_rounded,
                            iconColor: const Color(0xFFB388FF),
                            isNeutral: true,
                          ),
                          const SizedBox(width: 8),
                          _buildZoneTab(
                            zone: EcoLayerType.deepOcean,
                            title: 'Deep Zone',
                            subtitle: '45% Long-Term',
                            icon: Icons.dark_mode_rounded,
                            iconColor: const Color(0xFF40C4FF),
                            isSad: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white38, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAvatar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF0F243E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF29B6F6).withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF81D4FA), Color(0xFF0288D1)],
                  ),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Center(
                  child: Icon(Icons.cruelty_free, color: Colors.white, size: 20),
                ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFB300),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '27',
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Peggy Reef',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.edit, size: 10, color: Colors.white54),
                ],
              ),
              const SizedBox(height: 2),
              // XP bar
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.85,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF29B6F6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '85%',
                    style: GoogleFonts.inter(color: const Color(0xFF81D4FA), fontSize: 8),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildCurrencyPill({
    required IconData icon,
    required Color iconColor,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1E36),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Color(0xFF1E88E5),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add, color: Colors.white, size: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required bool hasPip,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF0D1E36),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(icon, color: Colors.white70, size: 18),
          ),
          if (hasPip)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF5252),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildZoneTab({
    required EcoLayerType zone,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    bool isSmile = false,
    bool isNeutral = false,
    bool isSad = false,
  }) {
    final isSelected = _activeZone == zone;

    return GestureDetector(
      onTap: () => _selectZone(zone),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0F3254)
              : const Color(0xFF081829).withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF00E5FF) : Colors.white12,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
                    blurRadius: 10,
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 10.5,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    color: isSelected ? const Color(0xFF80D8FF) : Colors.white38,
                    fontSize: 8.5,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
            Icon(
              isSmile
                  ? Icons.sentiment_satisfied_alt
                  : (isNeutral ? Icons.sentiment_neutral : Icons.sentiment_dissatisfied),
              size: 14,
              color: isSmile
                  ? const Color(0xFF69F0AE)
                  : (isNeutral ? const Color(0xFFFFD54F) : const Color(0xFFFF5252)),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // IN-WORLD ZONE HEALTH CARD (Floating on the left)
  // =========================================================================
  Widget _buildInWorldZoneCard() {
    String zoneName;
    String healthPercent;
    String healthLabel;
    Color accentColor;
    List<String> indicators;
    IconData moodIcon;
    Color moodColor;

    switch (_activeZone) {
      case EcoLayerType.surface:
        zoneName = 'SURFACE ZONE';
        healthPercent = '85%';
        healthLabel = 'Cash Flow Health';
        accentColor = const Color(0xFF00E5FF);
        indicators = ['Income Flow', 'Activity', 'Frequency'];
        moodIcon = Icons.sentiment_satisfied_alt;
        moodColor = const Color(0xFF69F0AE);
        break;
      case EcoLayerType.coralReef:
        zoneName = 'CORAL REEF';
        healthPercent = '92%';
        healthLabel = 'Stability Health';
        accentColor = const Color(0xFFFF4081);
        indicators = ['Savings Rate', 'Consistency', 'Growth'];
        moodIcon = Icons.sentiment_satisfied_alt;
        moodColor = const Color(0xFF69F0AE);
        break;
      case EcoLayerType.twilight:
        zoneName = 'EXOTIC ZONE';
        healthPercent = '68%';
        healthLabel = 'Optimization Health';
        accentColor = const Color(0xFF7C4DFF);
        indicators = ['Spending Control', 'Efficiency', 'Lifestyle Balance'];
        moodIcon = Icons.sentiment_neutral;
        moodColor = const Color(0xFFFFD54F);
        break;
      case EcoLayerType.deepOcean:
        zoneName = 'DEEP ZONE';
        healthPercent = '45%';
        healthLabel = 'Long-Term Health';
        accentColor = const Color(0xFF00B0FF);
        indicators = ['Investments', 'Net Worth Growth', 'Future Security'];
        moodIcon = Icons.sentiment_dissatisfied;
        moodColor = const Color(0xFFFF5252);
        break;
    }

    return GestureDetector(
      onTap: () => FinancialEchoSheet.show(context, _financialState),
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF061426).withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withValues(alpha: 0.45)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(2, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.waves, size: 12, color: accentColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    zoneName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  healthPercent,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Icon(moodIcon, size: 18, color: moodColor),
              ],
            ),
            Text(
              healthLabel,
              style: GoogleFonts.inter(color: Colors.white54, fontSize: 8),
            ),
            const SizedBox(height: 6),
            // Mini progress bar
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(2),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: double.tryParse(healthPercent.replaceAll('%', '')) != null
                    ? double.parse(healthPercent.replaceAll('%', '')) / 100.0
                    : 0.7,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accentColor.withValues(alpha: 0.7), accentColor],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Indicators',
              style: GoogleFonts.inter(
                color: Colors.white70,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            ...indicators.map(
              (ind) => Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        ind,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: Colors.white54, fontSize: 7.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // LEFT SIDEBAR (Daily, Quests, Collection, Events, Rankings, Settings)
  // =========================================================================
  Widget _buildLeftSidebar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF061426).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSidebarItem(icon: Icons.calendar_today, label: 'Daily', hasPip: true),
          _buildSidebarItem(icon: Icons.checklist_rtl, label: 'Quests'),
          _buildSidebarItem(
            icon: Icons.menu_book,
            label: 'Collection',
            onTap: () {
              setState(() {
                _showCollectionShelf = !_showCollectionShelf;
              });
            },
          ),
          _buildSidebarItem(icon: Icons.celebration, label: 'Events', hasPip: true),
          _buildSidebarItem(icon: Icons.emoji_events, label: 'Rankings'),
          _buildSidebarItem(
            icon: Icons.settings,
            label: 'Settings',
            onTap: widget.onOpenDlcManager,
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    bool hasPip = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ??
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: const Duration(milliseconds: 800),
                content: Text('$label menu opened'),
              ),
            );
          },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2644),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Icon(icon, color: Colors.white70, size: 16),
                ),
                if (hasPip)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF5252),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.inter(color: Colors.white60, fontSize: 7.5),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // RIGHT SIDEBAR (Yield Ticker, Auto Toggle, Camera, Expand)
  // =========================================================================
  Widget _buildRightSidebar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_isHudVisible) ...[
          // 18.6K Shells / min ticker badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF061426).withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFB74D).withValues(alpha: 0.5)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.egg, color: Color(0xFFFFB74D), size: 18),
                const SizedBox(height: 2),
                Text(
                  '18.6K',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
                Text(
                  'Shells / min',
                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 6.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Auto ON / OFF toggle
          GestureDetector(
            onTap: () {
              setState(() {
                _isAutoYieldOn = !_isAutoYieldOn;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF061426).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isAutoYieldOn ? const Color(0xFF69F0AE) : Colors.white24,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.grass,
                    color: _isAutoYieldOn ? const Color(0xFF69F0AE) : Colors.white38,
                    size: 16,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _isAutoYieldOn ? 'Auto' : 'Auto',
                    style: GoogleFonts.inter(color: Colors.white70, fontSize: 8),
                  ),
                  Text(
                    _isAutoYieldOn ? 'ON' : 'OFF',
                    style: GoogleFonts.inter(
                      color: _isAutoYieldOn ? const Color(0xFF69F0AE) : Colors.white38,
                      fontWeight: FontWeight.bold,
                      fontSize: 8.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Photo Camera Button
          _buildRightActionCircle(
            icon: Icons.camera_alt,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  duration: Duration(milliseconds: 1000),
                  content: Text('📸 Aquarium photo snapshot saved to gallery!'),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],

        // Expand / Collapse Fullscreen View
        _buildRightActionCircle(
          icon: _isHudVisible ? Icons.fullscreen : Icons.fullscreen_exit,
          onTap: () {
            setState(() {
              _isHudVisible = !_isHudVisible;
            });
          },
        ),
      ],
    );
  }

  Widget _buildRightActionCircle({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFF061426).withValues(alpha: 0.88),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  // =========================================================================
  // BOTTOM INTERFACE (Creature Drawer + Dock + Zone Overview)
  // =========================================================================
  Widget _buildBottomInterface() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFF020710).withValues(alpha: 0.98),
            const Color(0xFF030D1C).withValues(alpha: 0.88),
            Colors.transparent,
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Creature Collection Shelf (Collapsible)
          if (_showCollectionShelf) _buildCreatureCollectionShelf(),

          // Main Navigation Dock
          _buildDockBar(),

          // Ecosystem Overview Footer (Zone Thumbnails + Radial Health Gauge)
          _buildEcosystemFooter(),
        ],
      ),
    );
  }

  Widget _buildDockBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF091C33).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildDockItem(
              icon: Icons.storefront,
              label: 'Shop',
              color: const Color(0xFFFF8A65),
              onTap: () {
                AquascapeShopSheet.show(
                  context,
                  onInhabitantsChanged: () => _game.refreshInhabitants(),
                );
              },
            ),
            _buildDockItem(
              icon: Icons.set_meal,
              label: 'Creatures',
              color: const Color(0xFF29B6F6),
              hasBadge: true,
              badgeCount: '3',
              onTap: () {
                setState(() {
                  _showCollectionShelf = !_showCollectionShelf;
                });
              },
            ),
            _buildDockItem(
              icon: Icons.spa,
              label: 'Coral',
              color: const Color(0xFF81C784),
              onTap: () {
                AquascapeStorage().feedAll();
                _game.refreshInhabitants();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    duration: Duration(milliseconds: 1000),
                    content: Text('🪸 All reef corals fed with nutrients!'),
                  ),
                );
              },
            ),
            _buildDockItem(
              icon: Icons.military_tech,
              label: 'Achievements',
              color: const Color(0xFFFFB300),
              hasBadge: true,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AchievementsScreen()),
                );
              },
            ),
            _buildDockItem(
              icon: Icons.sailing,
              label: 'Prestige',
              color: const Color(0xFFCE93D8),
              onTap: () {
                _game.triggerWhale();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    duration: Duration(milliseconds: 1400),
                    content: Text('🐋 Ancient Blue Whale passes through the twilight ocean...'),
                  ),
                );
              },
            ),
            _buildDockItem(
              icon: Icons.sports_motorsports,
              label: 'Special',
              color: const Color(0xFFFFD54F),
              hasBadge: true,
              onTap: widget.onOpenDlcManager,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDockItem({
    required IconData icon,
    required String label,
    required Color color,
    bool hasBadge = false,
    String? badgeCount,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withValues(alpha: 0.4)),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              if (hasBadge)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF5252),
                      shape: BoxShape.circle,
                    ),
                    child: badgeCount != null
                        ? Text(
                            badgeCount,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 7.5,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : const SizedBox(width: 4, height: 4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.inter(color: Colors.white70, fontSize: 8.5),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CREATURE COLLECTION CAROUSEL DRAWER
  // =========================================================================
  Widget _buildCreatureCollectionShelf() {
    final starters = CreatureCatalogue.all.take(8).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF061426).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'CREATURE COLLECTION',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 9.5,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '73 / 108',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF00E5FF),
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    AquascapeShopSheet.show(
                      context,
                      onInhabitantsChanged: () => _game.refreshInhabitants(),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'View All',
                      style: GoogleFonts.inter(color: Colors.white70, fontSize: 8.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Horizontal Creature Cards
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: starters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = starters[index];
                  return _buildCreatureCard(item);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreatureCard(AquascapeCreatureItem item) {
    return GestureDetector(
      onTap: () => _handleCreatureTapped(item),
      child: Container(
        width: 66,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1E35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: item.id == 'c_sea_turtle'
                ? const Color(0xFF69F0AE).withValues(alpha: 0.7)
                : Colors.white12,
            width: item.id == 'c_sea_turtle' ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            // Preview
            Expanded(
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, _) {
                  return CustomPaint(
                    size: const Size(40, 30),
                    painter: _CreatureCardMiniPainter(
                      item: item,
                      animTime: _animController.value * 6.28,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 8,
              ),
            ),
            Text(
              item.tier.displayName,
              style: GoogleFonts.inter(
                color: const Color(0xFF81D4FA),
                fontSize: 6.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // ECOSYSTEM FOOTER (Zone Mini Thumbnails + 72% Overview Radial Ring)
  // =========================================================================
  Widget _buildEcosystemFooter() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
        child: Row(
          children: [
            // Explore Zones prompt
            Row(
              children: [
                const Icon(Icons.touch_app, size: 16, color: Colors.white54),
                const SizedBox(width: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Explore Zones',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Drag to scroll',
                      style: GoogleFonts.inter(color: Colors.white38, fontSize: 7),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(width: 12),

            // Mini Zone Preview Thumbnails
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildZoneMiniThumbnail(
                    zone: EcoLayerType.surface,
                    label: 'Surface',
                    colors: [const Color(0xFF64B5F6), const Color(0xFF1E88E5)],
                  ),
                  _buildZoneMiniThumbnail(
                    zone: EcoLayerType.coralReef,
                    label: 'Reef',
                    colors: [const Color(0xFF1E88E5), const Color(0xFF0D47A1)],
                  ),
                  _buildZoneMiniThumbnail(
                    zone: EcoLayerType.twilight,
                    label: 'Exotic',
                    colors: [const Color(0xFF0D47A1), const Color(0xFF1A1B4B)],
                  ),
                  _buildZoneMiniThumbnail(
                    zone: EcoLayerType.deepOcean,
                    label: 'Deep',
                    colors: [const Color(0xFF1A1B4B), const Color(0xFF050814)],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10),

            // Ecosystem Overview 72% Radial Ring
            GestureDetector(
              onTap: () => FinancialEchoSheet.show(context, _financialState),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF061426),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: 0.72,
                            strokeWidth: 3.5,
                            backgroundColor: Colors.white12,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF69F0AE)),
                          ),
                          Text(
                            '72%',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 7.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'OVERVIEW',
                          style: GoogleFonts.inter(
                            color: Colors.white70,
                            fontSize: 7,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Overall Health',
                          style: GoogleFonts.inter(color: const Color(0xFF69F0AE), fontSize: 6.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildZoneMiniThumbnail({
    required EcoLayerType zone,
    required String label,
    required List<Color> colors,
  }) {
    final isSelected = _activeZone == zone;

    return GestureDetector(
      onTap: () => _selectZone(zone),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 20,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors,
              ),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? const Color(0xFF00E5FF) : Colors.white24,
                width: isSelected ? 1.8 : 0.8,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              color: isSelected ? const Color(0xFF00E5FF) : Colors.white54,
              fontSize: 7.5,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreatureCardMiniPainter extends CustomPainter {
  final AquascapeCreatureItem item;
  final double animTime;

  _CreatureCardMiniPainter({required this.item, required this.animTime});

  @override
  void paint(Canvas canvas, Size size) {
    final def = CreatureRegistry.getDef(item.id);
    if (def != null) {
      def.paint(
        canvas,
        size,
        animTime,
        isFacingLeft: false,
      );
    } else {
      CreatureSpritePainter.paintCreature(
        canvas: canvas,
        size: size,
        item: item,
        animTime: animTime,
        isFacingLeft: false,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CreatureCardMiniPainter oldDelegate) => true;
}
