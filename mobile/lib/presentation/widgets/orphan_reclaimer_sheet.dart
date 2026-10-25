import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/reclaimer_report.dart';
import 'package:peggy/domain/services/orphan_reclaimer_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';

/// Interactive bottom sheet modal for the Orphan Subpocket & Goal Envelope Reclaimer.
class OrphanReclaimerSheet extends StatefulWidget {
  final OrphanReclaimerService? reclaimerService;
  final PocketService? pocketService;

  const OrphanReclaimerSheet({
    super.key,
    this.reclaimerService,
    this.pocketService,
  });

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const OrphanReclaimerSheet(),
    );
  }

  @override
  State<OrphanReclaimerSheet> createState() => _OrphanReclaimerSheetState();
}

class _OrphanReclaimerSheetState extends State<OrphanReclaimerSheet> {
  late final OrphanReclaimerService _reclaimerService;
  late final PocketService _pocketService;

  final NumberFormat _currencyFormat = NumberFormat('#,###', 'id_ID');

  bool _isLoading = true;
  bool _isReclaiming = false;
  ReclaimerScanReport _scanReport = ReclaimerScanReport.empty();
  List<ReclaimerExecutionReport> _auditHistory = [];
  List<Pocket> _availablePockets = [];
  String? _selectedDestinationPocketId;
  bool _autoReclaimEnabled = true;

  @override
  void initState() {
    super.initState();
    _reclaimerService = widget.reclaimerService ?? OrphanReclaimerService();
    _pocketService = widget.pocketService ?? PocketService();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    setState(() => _isLoading = true);
    if (_pocketService.getAll().isEmpty) {
      await _pocketService.initialize();
    }
    final pockets = _pocketService.getAll();
    final autoSweep = await _reclaimerService.isAutoReclaimEnabled();
    final history = await _reclaimerService.getAuditHistory();
    final scan = await _reclaimerService.scanOrphans();

    String? defaultPocketId;
    if (pockets.isNotEmpty) {
      final cashOrMain = pockets
          .where((p) => p.type == PocketType.cash || p.name.toLowerCase().contains('main'))
          .firstOrNull;
      defaultPocketId = cashOrMain?.id ?? pockets.first.id;
    }

    if (mounted) {
      setState(() {
        _availablePockets = pockets;
        _selectedDestinationPocketId = defaultPocketId;
        _autoReclaimEnabled = autoSweep;
        _auditHistory = history;
        _scanReport = scan;
        _isLoading = false;
      });
    }
  }

  Future<void> _runScan() async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    final scan = await _reclaimerService.scanOrphans();
    if (mounted) {
      setState(() {
        _scanReport = scan;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            scan.hasOrphans
                ? 'Scan found ${scan.totalOrphansCount} orphan envelope(s).'
                : 'Integrity scan verified: All envelopes healthy.',
          ),
          backgroundColor: scan.hasOrphans ? const Color(0xFFD97706) : const Color(0xFF059669),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _executeReclaim() async {
    HapticFeedback.mediumImpact();
    setState(() => _isReclaiming = true);

    try {
      final execution = await _reclaimerService.reclaimOrphans(
        targetPocketId: _selectedDestinationPocketId,
        rebindGoals: true,
      );

      final history = await _reclaimerService.getAuditHistory();
      final scan = await _reclaimerService.scanOrphans();

      if (mounted) {
        setState(() {
          _auditHistory = history;
          _scanReport = scan;
          _isReclaiming = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Successfully swept Rp ${_currencyFormat.format(execution.totalFundsReclaimed)} back to ${execution.destinationPocketName}!',
            ),
            backgroundColor: const Color(0xFF059669),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isReclaiming = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error executing reclaim: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D9488).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.auto_fix_high_rounded,
                    color: Color(0xFF0D9488),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Envelope Reclaimer',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ledger Integrity & Stranded Fund Recovery',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status Card
                        _buildStatusCard(isDark),

                        const SizedBox(height: 16),

                        // Destination Pocket Selector
                        _buildDestinationPicker(cardBg, borderColor, isDark),

                        const SizedBox(height: 16),

                        // Auto Sweep Toggle
                        _buildAutoSweepToggle(cardBg, borderColor, isDark),

                        const SizedBox(height: 20),

                        // Stranded Envelopes List
                        if (_scanReport.hasOrphans) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Detected Orphan Envelopes (${_scanReport.totalOrphansCount})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _runScan,
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Re-Scan', style: TextStyle(fontSize: 13)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ..._scanReport.orphanSubpockets.map(
                            (s) => _buildOrphanItemTile(s, cardBg, borderColor, isDark),
                          ),
                          ..._scanReport.orphanGoals.map(
                            (g) => _buildOrphanItemTile(g, cardBg, borderColor, isDark),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Audit History Section
                        if (_auditHistory.isNotEmpty) ...[
                          const Text(
                            'Reclamation Sweep History',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ..._auditHistory.take(5).map(
                                (h) => _buildHistoryCard(h, cardBg, borderColor, isDark),
                              ),
                          const SizedBox(height: 20),
                        ],
                      ],
                    ),
                  ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: sheetBg,
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _runScan,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Scan Now'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_scanReport.hasOrphans && !_isReclaiming)
                          ? _executeReclaim
                          : null,
                      icon: _isReclaiming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.savings_outlined),
                      label: Text(
                        _scanReport.hasOrphans
                            ? 'Reclaim Rp ${_currencyFormat.format(_scanReport.totalStrandedFunds)}'
                            : 'All Envelopes Intact',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(bool isDark) {
    final hasOrphans = _scanReport.hasOrphans;
    final primaryColor = hasOrphans ? const Color(0xFFD97706) : const Color(0xFF059669);
    final gradientColors = hasOrphans
        ? [const Color(0xFF7C2D12), const Color(0xFF9A3412)]
        : [const Color(0xFF064E3B), const Color(0xFF065F46)];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasOrphans ? Icons.warning_amber_rounded : Icons.verified_user_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasOrphans
                      ? '${_scanReport.totalOrphansCount} Orphan Envelopes Found'
                      : 'All Envelopes Connected',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasOrphans
                      ? 'Stranded: Rp ${_currencyFormat.format(_scanReport.totalStrandedFunds)} across deleted master pockets.'
                      : 'Subpockets and goal allocations reference valid parent pockets.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDestinationPicker(Color cardBg, Color borderColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.call_received_rounded, size: 18, color: Color(0xFF0D9488)),
              const SizedBox(width: 8),
              const Text(
                'Destination Pocket for Reclaimed Funds',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _selectedDestinationPocketId,
            isExpanded: true,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: borderColor),
              ),
            ),
            items: _availablePockets.map((p) {
              return DropdownMenuItem(
                value: p.id,
                child: Row(
                  children: [
                    Icon(
                      p.type == PocketType.bank
                          ? Icons.account_balance_rounded
                          : p.type == PocketType.ewallet
                              ? Icons.smartphone_rounded
                              : Icons.payments_rounded,
                      size: 18,
                      color: const Color(0xFF0D9488),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${p.name} (Rp ${_currencyFormat.format(p.balance)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedDestinationPocketId = val);
                _reclaimerService.setPreferredTargetPocketId(val);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAutoSweepToggle(Color cardBg, Color borderColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0D9488).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              size: 20,
              color: Color(0xFF0D9488),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Auto-Sweep on Pocket Deletion',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  'Automatically sweeps funds to main balance when pocket is deleted',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _autoReclaimEnabled,
            activeColor: const Color(0xFF0D9488),
            onChanged: (val) {
              setState(() => _autoReclaimEnabled = val);
              _reclaimerService.setAutoReclaimEnabled(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOrphanItemTile(OrphanItem item, Color cardBg, Color borderColor, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: item.isSubpocket
                  ? const Color(0xFF0284C7).withValues(alpha: 0.15)
                  : const Color(0xFF8B5CF6).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              item.isSubpocket ? Icons.folder_open_rounded : Icons.flag_rounded,
              color: item.isSubpocket ? const Color(0xFF0284C7) : const Color(0xFF8B5CF6),
              size: 20,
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
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.isSubpocket ? 'SUBPOCKET' : 'GOAL',
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Missing Parent ID: ${item.originalPocketId}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Rp ${_currencyFormat.format(item.amount)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D9488),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(
    ReclaimerExecutionReport history,
    Color cardBg,
    Color borderColor,
    bool isDark,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.history_rounded, size: 20, color: Color(0xFF0D9488)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Swept to ${history.destinationPocketName}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  '${history.reclaimedSubpocketsCount} subpockets, ${history.reclaimedGoalsCount} goals • ${dateFormat.format(history.timestamp)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : Colors.black45,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '+Rp ${_currencyFormat.format(history.totalFundsReclaimed)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF10B981),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
