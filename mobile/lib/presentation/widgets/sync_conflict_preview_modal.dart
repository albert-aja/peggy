import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/data/models/sync_conflict_item.dart';

/// Modal bottom sheet presenting an offline synchronization conflict-resolution
/// review and partial synchronization preview.
///
/// Follows Peggy's local-first architecture and financial integrity rules:
/// - Visualizes side-by-side local vs server discrepancies
/// - Highlights financially significant changes (amount, pocket, type)
/// - Revalidates resolutions atomically against server state
/// - Allows leaving unresolved items in local SQLite for later review
class SyncConflictPreviewModal extends StatefulWidget {
  final OfflineSyncService syncService;
  final List<SyncConflictItem>? initialConflicts;

  const SyncConflictPreviewModal({
    super.key,
    required this.syncService,
    this.initialConflicts,
  });

  static Future<void> show(
    BuildContext context, {
    OfflineSyncService? syncService,
    List<SyncConflictItem>? initialConflicts,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SyncConflictPreviewModal(
        syncService: syncService ?? OfflineSyncService(),
        initialConflicts: initialConflicts,
      ),
    );
  }

  @override
  State<SyncConflictPreviewModal> createState() =>
      _SyncConflictPreviewModalState();
}

class _SyncConflictPreviewModalState extends State<SyncConflictPreviewModal> {
  List<SyncConflictItem> _conflicts = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  // Track user-selected resolution for each conflict item
  final Map<String, String> _selectedResolutions = {};

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final DateFormat _dateFormat = DateFormat('dd MMM yyyy, HH:mm');

  @override
  void initState() {
    super.initState();
    if (widget.initialConflicts != null) {
      _conflicts = widget.initialConflicts!;
      _isLoading = false;
      for (final item in _conflicts) {
        _selectedResolutions[item.id] ??= 'KEEP_LOCAL';
      }
    } else {
      _loadConflicts();
    }
  }

  Future<void> _loadConflicts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await widget.syncService.getUnresolvedConflicts();
      setState(() {
        _conflicts = list;
        _isLoading = false;
        for (final item in list) {
          _selectedResolutions[item.id] ??= 'KEEP_LOCAL';
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load conflicts: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitResolution(SyncConflictItem conflict) async {
    final resolution = _selectedResolutions[conflict.id] ?? 'KEEP_LOCAL';

    if (resolution == 'DECIDE_LATER') {
      Navigator.pop(context);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final success = await widget.syncService.resolveConflict(
      conflict: conflict,
      resolutionType: resolution,
    );

    if (!mounted) return;

    if (success) {
      setState(() {
        _isSubmitting = false;
        _successMessage = 'Conflict resolved successfully!';
      });
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await _loadConflicts();
      if (_conflicts.isEmpty) {
        Navigator.pop(context);
      }
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage = widget.syncService.lastSyncError.value ??
            'Failed to resolve conflict. Server state may have changed.';
      });
      // Refresh list in case stale preview occurred
      await _loadConflicts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[700] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            // Header with sync summary counters
            _buildHeader(context, isDark),

            const Divider(height: 1),

            // Notification banners
            if (_errorMessage != null)
              Container(
                color: Colors.redAccent.withOpacity(0.12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            if (_successMessage != null)
              Container(
                color: AppColors.incomeGreen.withOpacity(0.12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: AppColors.incomeGreen, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _successMessage!,
                        style: const TextStyle(color: AppColors.incomeGreen, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            // Content body
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _conflicts.isEmpty
                      ? _buildEmptyState(context, isDark)
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: _conflicts.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 16),
                          itemBuilder: (ctx, index) {
                            return _buildConflictCard(ctx, _conflicts[index], isDark);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.sync_problem_rounded,
                      color: Colors.amber,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Offline Sync Conflict Review',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
                tooltip: 'Close and decide later',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Your device was offline. One or more transactions have conflicting updates.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),

          // Summary Stats Pill Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildSummaryBadge(
                  icon: Icons.check_circle_outline,
                  color: AppColors.incomeGreen,
                  label: 'Independent Synced',
                  count: 'Auto',
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<int>(
                  valueListenable: widget.syncService.conflictCount,
                  builder: (_, count, __) => _buildSummaryBadge(
                    icon: Icons.warning_amber_rounded,
                    color: Colors.amber,
                    label: 'Awaiting Review',
                    count: '$count',
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<int>(
                  valueListenable: widget.syncService.pendingCount,
                  builder: (_, count, __) => _buildSummaryBadge(
                    icon: Icons.pending_actions_outlined,
                    color: AppColors.transferBlue,
                    label: 'Pending Queue',
                    count: '$count',
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBadge({
    required IconData icon,
    required Color color,
    required String label,
    required String count,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.grey[300] : Colors.grey[800],
            ),
          ),
          Text(
            count,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.done_all_rounded,
              size: 54,
              color: AppColors.incomeGreen,
            ),
            const SizedBox(height: 16),
            const Text(
              'All Changes Synchronized',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'No pending conflicts. Your offline mutations have been safely reconciled.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConflictCard(BuildContext context, SyncConflictItem conflict, bool isDark) {
    final local = conflict.localPayload;
    final server = conflict.serverPayload;

    final localTitle = (local['title'] ?? local['merchant_name'] ?? 'Local Transaction').toString();
    final localAmount = (local['amount'] as num?)?.toDouble() ?? 0.0;
    final serverAmount = (server['amount'] as num?)?.toDouble() ?? 0.0;

    final isAmountConflicting = conflict.conflictingFields.contains('amount');
    final isMerchantConflicting = conflict.conflictingFields.contains('merchantName');
    final currentChoice = _selectedResolutions[conflict.id] ?? 'KEEP_LOCAL';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Title Bar
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              conflict.conflictReason.replaceAll('_', ' '),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Version: device v${conflict.localVersion} vs server v${conflict.serverVersion}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(
                  _currencyFormat.format(localAmount),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isAmountConflicting ? Colors.orange : AppColors.expenseRed,
                  ),
                ),
              ],
            ),
          ),

          // Conflicting Fields Alert Pills
          if (conflict.conflictingFields.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: conflict.conflictingFields.map((field) {
                  return Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Colors.amber.withOpacity(0.12),
                    side: BorderSide(color: Colors.amber.withOpacity(0.4)),
                    label: Text(
                      'Diff: $field',
                      style: const TextStyle(fontSize: 11, color: Colors.amber),
                    ),
                  );
                }).toList(),
              ),
            ),

          const SizedBox(height: 10),

          // Side-by-side comparison box
          _buildSideBySideComparison(local, server, isDark, isAmountConflicting, isMerchantConflicting),

          const SizedBox(height: 12),

          // Resolution Radio Selection
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose Resolution:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),

                _buildResolutionOption(
                  id: conflict.id,
                  value: 'KEEP_LOCAL',
                  title: 'Keep Local Version',
                  subtitle: 'Apply your device edits to the server record.',
                  currentGroupValue: currentChoice,
                  isDark: isDark,
                ),

                _buildResolutionOption(
                  id: conflict.id,
                  value: 'KEEP_SERVER',
                  title: 'Keep Server Version',
                  subtitle: 'Discard local changes and accept server data (${_currencyFormat.format(serverAmount)}).',
                  currentGroupValue: currentChoice,
                  isDark: isDark,
                ),

                if (conflict.allowedResolutions.contains('MERGE_COMPATIBLE'))
                  _buildResolutionOption(
                    id: conflict.id,
                    value: 'MERGE_COMPATIBLE',
                    title: 'Merge Compatible Fields',
                    subtitle: 'Keep remote financial numbers and apply local notes/merchant details.',
                    currentGroupValue: currentChoice,
                    isDark: isDark,
                  ),

                if (conflict.allowedResolutions.contains('RECREATE_NEW'))
                  _buildResolutionOption(
                    id: conflict.id,
                    value: 'RECREATE_NEW',
                    title: 'Recreate as New Transaction',
                    subtitle: 'Server record was voided/deleted. Create as fresh entry.',
                    currentGroupValue: currentChoice,
                    isDark: isDark,
                  ),

                _buildResolutionOption(
                  id: conflict.id,
                  value: 'DECIDE_LATER',
                  title: 'Leave Unresolved (Decide Later)',
                  subtitle: 'Keep this mutation safe in your outbox without applying now.',
                  currentGroupValue: currentChoice,
                  isDark: isDark,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Commit button
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.darkBg,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _isSubmitting ? null : () => _submitResolution(conflict),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      currentChoice == 'DECIDE_LATER'
                          ? 'Leave Unresolved & Close'
                          : 'Confirm & Apply Resolution',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideBySideComparison(
    Map<String, dynamic> local,
    Map<String, dynamic> server,
    bool isDark,
    bool isAmountConflicting,
    bool isMerchantConflicting,
  ) {
    final localAmount = (local['amount'] as num?)?.toDouble() ?? 0.0;
    final serverAmount = (server['amount'] as num?)?.toDouble() ?? 0.0;
    final localMerchant = (local['title'] ?? local['merchant_name'] ?? 'Local').toString();
    final serverMerchant = (server['merchantName'] ?? server['title'] ?? 'Server').toString();
    final localType = (local['type'] ?? 'expense').toString();
    final serverType = (server['type'] ?? 'expense').toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.phone_android, size: 14, color: AppColors.transferBlue),
                      const SizedBox(width: 4),
                      Text(
                        'Your Local Change',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.transferBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_outlined, size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        'Server State',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            _buildDiffRow('Amount', _currencyFormat.format(localAmount), _currencyFormat.format(serverAmount), isAmountConflicting),
            const SizedBox(height: 6),
            _buildDiffRow('Merchant', localMerchant, serverMerchant, isMerchantConflicting),
            const SizedBox(height: 6),
            _buildDiffRow('Type', localType.toUpperCase(), serverType.toUpperCase(), localType != serverType),
          ],
        ),
      ),
    );
  }

  Widget _buildDiffRow(String label, String localVal, String serverVal, bool isDiff) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isDiff ? Colors.blue.withOpacity(0.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              localVal,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isDiff ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isDiff ? Colors.amber.withOpacity(0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              serverVal,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isDiff ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResolutionOption({
    required String id,
    required String value,
    required String title,
    required String subtitle,
    required String currentGroupValue,
    required bool isDark,
  }) {
    final isSelected = currentGroupValue == value;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedResolutions[id] = value;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.blue.withOpacity(0.12) : Colors.blue.withOpacity(0.06))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.blue : (isDark ? Colors.grey[800]! : Colors.grey[300]!),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Radio<String>(
              value: value,
              groupValue: currentGroupValue,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedResolutions[id] = val;
                  });
                }
              },
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
