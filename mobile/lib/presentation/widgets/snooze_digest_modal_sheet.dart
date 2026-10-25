import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/snooze_digest_item.dart';
import 'package:peggy/domain/services/snooze_digest_service.dart';

/// Interactive modal bottom sheet providing daily morning review of snoozed
/// recurring commitments nearing their expiration window with 1-tap options:
/// "Execute Now", "Re-Snooze +3 Days", and "Skip Cycle".
class SnoozeDigestModalSheet extends StatefulWidget {
  final SnoozeDigestService? service;
  final SnoozeDigestSummary? initialSummary;
  final VoidCallback? onActionsCompleted;

  const SnoozeDigestModalSheet({
    super.key,
    this.service,
    this.initialSummary,
    this.onActionsCompleted,
  });

  static Future<void> show(
    BuildContext context, {
    SnoozeDigestService? service,
    SnoozeDigestSummary? initialSummary,
    VoidCallback? onActionsCompleted,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SnoozeDigestModalSheet(
        service: service,
        initialSummary: initialSummary,
        onActionsCompleted: onActionsCompleted,
      ),
    );
  }

  @override
  State<SnoozeDigestModalSheet> createState() => _SnoozeDigestModalSheetState();
}

class _SnoozeDigestModalSheetState extends State<SnoozeDigestModalSheet> {
  late final SnoozeDigestService _service;
  SnoozeDigestSummary? _summary;
  bool _isLoading = true;
  final Set<String> _processingItemIds = {};

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? SnoozeDigestService();
    if (widget.initialSummary != null) {
      _summary = widget.initialSummary;
      _isLoading = false;
    } else {
      _loadDigest();
    }
  }

  Future<void> _loadDigest() async {
    setState(() => _isLoading = true);
    try {
      final summary = await _service.generateDigest();
      if (mounted) {
        setState(() {
          _summary = summary;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleExecute(SnoozeDigestItem item) async {
    setState(() => _processingItemIds.add(item.id));
    try {
      await _service.executeCommitmentNow(item, bypassAuth: true);
      if (mounted) {
        setState(() {
          _summary = _summary?.copyWithItemAction(
            itemId: item.id,
            actionState: SnoozeDigestActionState.executed,
          );
          _processingItemIds.remove(item.id);
        });
        widget.onActionsCompleted?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Executed "${item.title}" to ledger!'),
            backgroundColor: AppColors.incomeGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processingItemIds.remove(item.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to execute: $e'),
            backgroundColor: AppColors.expenseRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleReSnooze(SnoozeDigestItem item) async {
    setState(() => _processingItemIds.add(item.id));
    try {
      final targetDate = await _service.resnoozeCommitmentPlus3Days(item);
      final dateStr = DateFormat('MMM d').format(targetDate);
      if (mounted) {
        setState(() {
          _summary = _summary?.copyWithItemAction(
            itemId: item.id,
            actionState: SnoozeDigestActionState.reSnoozed,
          );
          _processingItemIds.remove(item.id);
        });
        widget.onActionsCompleted?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Postponed "${item.title}" +3 days to $dateStr.'),
            backgroundColor: const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processingItemIds.remove(item.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to re-snooze: $e'),
            backgroundColor: AppColors.expenseRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleSkip(SnoozeDigestItem item) async {
    setState(() => _processingItemIds.add(item.id));
    try {
      await _service.skipCommitmentCycle(item);
      if (mounted) {
        setState(() {
          _summary = _summary?.copyWithItemAction(
            itemId: item.id,
            actionState: SnoozeDigestActionState.skipped,
          );
          _processingItemIds.remove(item.id);
        });
        widget.onActionsCompleted?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Skipped "${item.title}" this cycle. No money deducted.'),
            backgroundColor: const Color(0xFF475569),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processingItemIds.remove(item.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to skip: $e'),
            backgroundColor: AppColors.expenseRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header banner
              _buildHeader(),
              const SizedBox(height: 16),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_summary == null || _summary!.items.isEmpty)
                _buildEmptyState()
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final item in _summary!.items) ...[
                          _buildCommitmentCard(item),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBg,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    _summary?.allResolved == true
                        ? 'Done (All Resolved)'
                        : 'Close Digest',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wb_sunny_rounded,
              color: Color(0xFFD97706),
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Smart Snooze Digest',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _summary == null || _summary!.items.isEmpty
                      ? 'No snoozed commitments waking up today'
                      : '${_summary!.totalCount} commitment${_summary!.totalCount > 1 ? 's' : ''} nearing snooze expiry (${_summary!.formattedTotal})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.grey100,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              size: 48,
              color: AppColors.incomeGreen,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'All Caught Up!',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.darkBg,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'None of your recurring commitments have expiring snooze windows.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildCommitmentCard(SnoozeDigestItem item) {
    final isProcessing = _processingItemIds.contains(item.id);
    final isResolved = item.isResolved;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isResolved ? AppColors.grey300 : const Color(0xFFFDE68A),
          width: isResolved ? 1 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Title, Expiry Badge, Amount
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkBg,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.grey100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.cadenceLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.grey700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Timing details
                    Text(
                      'Snoozed Until: ${item.formattedSnoozeDate} (Cadence: ${item.formattedOriginalDate})',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.formattedAmount,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBg,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: item.isExpired
                          ? AppColors.expenseRed.withValues(alpha: 0.12)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.expirationBadgeText,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: item.isExpired
                            ? AppColors.expenseRed
                            : const Color(0xFFD97706),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.grey200),
          const SizedBox(height: 10),

          // Action row or resolved status
          if (isProcessing)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (isResolved)
            _buildResolvedBanner(item)
          else
            _buildActionButtons(item),
        ],
      ),
    );
  }

  Widget _buildResolvedBanner(SnoozeDigestItem item) {
    IconData icon;
    Color color;
    String text;

    switch (item.actionState) {
      case SnoozeDigestActionState.executed:
        icon = Icons.check_circle_rounded;
        color = AppColors.incomeGreen;
        text = 'Executed to Ledger (Cadence Advanced)';
        break;
      case SnoozeDigestActionState.reSnoozed:
        icon = Icons.snooze_rounded;
        color = const Color(0xFFD97706);
        text = 'Re-Snoozed +3 Days';
        break;
      case SnoozeDigestActionState.skipped:
        icon = Icons.skip_next_rounded;
        color = const Color(0xFF64748B);
        text = 'Cycle Skipped (Zero Balance Impact)';
        break;
      case SnoozeDigestActionState.none:
        return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            text,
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

  Widget _buildActionButtons(SnoozeDigestItem item) {
    return Row(
      children: [
        // 1-Tap Option 1: Execute Now
        Expanded(
          flex: 4,
          child: ElevatedButton.icon(
            onPressed: () => _handleExecute(item),
            icon: const Icon(Icons.flash_on_rounded, size: 14),
            label: const Text(
              'Execute Now',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.incomeGreen,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(width: 6),

        // 1-Tap Option 2: Re-Snooze +3 Days
        Expanded(
          flex: 4,
          child: ElevatedButton.icon(
            onPressed: () => _handleReSnooze(item),
            icon: const Icon(Icons.snooze_rounded, size: 14),
            label: const Text(
              'Re-Snooze +3d',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFEF3C7),
              foregroundColor: const Color(0xFF92400E),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Color(0xFFFDE68A)),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(width: 6),

        // 1-Tap Option 3: Skip Cycle
        Expanded(
          flex: 3,
          child: OutlinedButton.icon(
            onPressed: () => _handleSkip(item),
            icon: const Icon(Icons.skip_next_rounded, size: 14),
            label: const Text(
              'Skip',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF475569),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
          ),
        ),
      ],
    );
  }
}
