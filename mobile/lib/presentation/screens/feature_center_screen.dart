import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/core/feature_registry/feature_registry.dart';

class FeatureCenterScreen extends StatefulWidget {
  const FeatureCenterScreen({super.key});

  @override
  State<FeatureCenterScreen> createState() => _FeatureCenterScreenState();
}

class _FeatureCenterScreenState extends State<FeatureCenterScreen> {
  final FeatureRegistry _registry = FeatureRegistry();
  String _selectedCategory = 'ALL';
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _registry.initialize();
  }

  Future<void> _refreshCatalog() async {
    setState(() => _isRefreshing = true);
    await _registry.fetchRemoteCatalog();
    if (mounted) {
      setState(() => _isRefreshing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Module catalog & availability updated'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Feature Center',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        actions: [
          IconButton(
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
            tooltip: 'Check Remote Availability',
            onPressed: _isRefreshing ? null : _refreshCatalog,
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'About Modular Packs',
            onPressed: () => _showArchitectureInfoModal(context),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _registry,
        builder: (context, _) {
          final modules = _registry.getAllModules();
          final activeCount = _registry.getActiveModules().length;
          final totalCount = modules.length;
          final double totalSizeMb = _registry
              .getActiveModules()
              .fold(0.0, (acc, m) => acc + m.metadata.estimatedSizeMb);

          final filteredModules = _selectedCategory == 'ALL'
              ? modules
              : modules
                  .where((m) =>
                      m.metadata.category == _selectedCategory ||
                      (m.isCore && _selectedCategory == 'CORE'))
                  .toList();

          return CustomScrollView(
            slivers: [
              // Hero Summary Card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _buildHeroMetricsCard(
                    activeCount: activeCount,
                    totalCount: totalCount,
                    totalSizeMb: totalSizeMb,
                    isDark: isDark,
                  ),
                ),
              ),

              // Filter Chips
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('ALL', 'All Modules', isDark),
                        const SizedBox(width: 8),
                        _buildFilterChip('INTELLIGENCE', 'Intelligence & Rates', isDark),
                        const SizedBox(width: 8),
                        _buildFilterChip('EDUCATION', 'Learning', isDark),
                        const SizedBox(width: 8),
                        _buildFilterChip('GAMIFICATION', 'Simulation', isDark),
                      ],
                    ),
                  ),
                ),
              ),

              // Module Cards List
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final module = filteredModules[index];
                      return _buildModuleCard(module, isDark);
                    },
                    childCount: filteredModules.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroMetricsCard({
    required int activeCount,
    required int totalCount,
    required double totalSizeMb,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF042F2E), const Color(0xFF134E4A), const Color(0xFF0F172A)]
              : [const Color(0xFF0F766E), const Color(0xFF115E59), const Color(0xFF0D9488)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'MODULAR ARCHITECTURE',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.extension_rounded, color: Colors.white70, size: 20),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Customize Your Peggy Experience',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enable or disable optional feature packs independently. Disabling an extension stops unnecessary background jobs while preserving all saved progress.',
            style: GoogleFonts.inter(
              color: Colors.white70,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withValues(alpha: 0.15), height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetricStat('Active Packs', '$activeCount / $totalCount'),
              Container(
                width: 1,
                height: 24,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              _buildMetricStat('Asset Footprint', '~${totalSizeMb.toStringAsFixed(1)} MB'),
              Container(
                width: 1,
                height: 24,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              _buildMetricStat('Core Health', 'Optimal'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.inter(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String key, String label, bool isDark) {
    final isSelected = _selectedCategory == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0F766E)
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0F766E)
                : (isDark ? Colors.white12 : Colors.grey.shade300),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.grey.shade700),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildModuleCard(FeatureModule module, bool isDark) {
    final meta = module.metadata;
    final isAvailable = _registry.isModuleAvailable(meta.id);
    final isEnabled = _registry.isModuleEnabled(meta.id);
    final isActive = _registry.isModuleActive(meta.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? (isDark ? const Color(0xFF0F766E).withValues(alpha: 0.5) : const Color(0xFF14B8A6).withValues(alpha: 0.4))
              : (isDark ? Colors.white10 : Colors.grey.shade200),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Module Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFF0F766E).withValues(alpha: 0.15)
                      : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  meta.icon,
                  color: isActive ? const Color(0xFF0F766E) : (isDark ? Colors.white54 : Colors.grey.shade500),
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),

              // Title and Badges
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            meta.name,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (meta.isCore)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'CORE',
                              style: GoogleFonts.inter(
                                color: Colors.blueAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'v${meta.version} · ${meta.category}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),

              // Switch / Lock
              if (meta.isCore)
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.lock_rounded, size: 20, color: Colors.blueAccent),
                )
              else
                Switch.adaptive(
                  value: isEnabled && isAvailable,
                  activeColor: const Color(0xFF0F766E),
                  onChanged: isAvailable
                      ? (value) => _toggleModule(meta.id, value)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            meta.description,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: isDark ? Colors.white70 : Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),

          // Metadata Chips Row
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildCardPill(
                icon: Icons.storage_outlined,
                label: meta.estimatedSizeMb > 0
                    ? '~${meta.estimatedSizeMb} MB'
                    : 'Bundled',
                isDark: isDark,
              ),
              _buildCardPill(
                icon: meta.requiresNetwork ? Icons.cloud_outlined : Icons.offline_pin_outlined,
                label: meta.requiresNetwork ? 'Requires Internet' : 'Offline Ready',
                isDark: isDark,
              ),
              if (!isAvailable)
                _buildCardPill(
                  icon: Icons.warning_amber_rounded,
                  label: 'Admin Restricted',
                  color: Colors.redAccent,
                  isDark: isDark,
                ),
            ],
          ),

          // Missing Dependencies alert
          if (isAvailable && _registry.getMissingDependencies(meta.id).isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Requires module: ${_registry.getMissingDependencies(meta.id).join(", ")}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.amber.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardPill({
    required IconData icon,
    required String label,
    Color? color,
    required bool isDark,
  }) {
    final effectiveColor =
        color ?? (isDark ? Colors.white60 : Colors.grey.shade600);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: effectiveColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: effectiveColor,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleModule(String id, bool enable) async {
    final missing = _registry.getMissingDependencies(id);
    if (enable && missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Cannot activate pack. Please activate required dependencies first: ${missing.join(", ")}'),
          backgroundColor: Colors.amber.shade900,
        ),
      );
      return;
    }

    final success = await _registry.setModuleEnabled(id, enable);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update module state.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showArchitectureInfoModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Modular Architecture Guarantee',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Text(
          '• Money Management Core is permanent and locked for financial security.\n\n'
          '• Disabling optional packs halts module-specific background polling and network work.\n\n'
          '• All local offline records, achievements, and layout configurations are safely retained.\n\n'
          '• Optional modules never access or compromise financial ledger balances directly.',
          style: GoogleFonts.inter(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }
}
