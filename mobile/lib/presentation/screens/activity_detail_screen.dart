import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/calendar_activity.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/presentation/screens/activity_form_screen.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';

/// Screen displaying the full details of a calendar activity.
///
/// Supports:
///  - Viewing event details (title, date, time, budget, note, status)
///  - Managing recurrence series vs single occurrence
///  - Post-activity follow-up actions (record transaction, no spend, remind later)
///  - Cancelling or skipping occurrences safely without touching historical records
class ActivityDetailScreen extends StatefulWidget {
  final CalendarActivity activity;

  const ActivityDetailScreen({super.key, required this.activity});

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  late CalendarActivity _activity;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
  }

  void _syncFromProvider() {
    final provider = context.read<ActivityProvider>();
    final matches = provider.activitiesForSelectedDay.where((a) => a.id == _activity.id);
    if (matches.isNotEmpty && mounted) {
      setState(() => _activity = matches.first);
    }
  }

  Future<void> _editActivity() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityFormScreen(activity: _activity),
      ),
    );
    if (result == true && mounted) {
      _syncFromProvider();
    }
  }

  Future<void> _recordTransaction() async {
    final result = await Navigator.push<Transaction?>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          initialTitle: _activity.title,
          initialDate: _activity.date,
          initialAmount: _activity.budget,
        ),
      ),
    );

    if (result != null && mounted) {
      await context
          .read<ActivityProvider>()
          .associateTransaction(_activity.id, result.id);
      _syncFromProvider();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction recorded and linked!')),
        );
      }
    }
  }

  Future<void> _confirmNoSpending() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm No Spending'),
        content: const Text(
          'Mark this activity as reviewed with zero spending recorded? Your pocket balances will remain unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBg),
            child: const Text('Confirm No Spending'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<ActivityProvider>().confirmNoSpending(_activity.id);
      _syncFromProvider();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marked as reviewed (no spending).')),
        );
      }
    }
  }

  Future<void> _snoozeReminder() async {
    await context.read<ActivityProvider>().snoozeFollowUp(_activity.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder postponed.')),
      );
    }
  }

  Future<void> _completeReview() async {
    await context
        .read<ActivityProvider>()
        .markReviewedWithTransaction(_activity.id);
    _syncFromProvider();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity marked as fully reviewed.')),
      );
    }
  }

  Future<void> _handleDeleteOrCancel() async {
    final provider = context.read<ActivityProvider>();

    if (!_activity.isRecurring) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cancel Activity'),
          content: const Text('Are you sure you want to cancel this activity?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Cancel Activity'),
            ),
          ],
        ),
      );

      if (confirm == true && mounted) {
        await provider.cancelActivity(_activity.id);
        if (mounted) Navigator.pop(context);
      }
      return;
    }

    // Recurring activity cancellation choices
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Recurring Activity'),
        content: const Text(
          'Choose the scope of cancellation. Past occurrences and financial records will be preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Back'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, 'skip'),
            child: const Text('Skip This Occurrence'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'future'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Cancel Future Events'),
          ),
        ],
      ),
    );

    if (choice == 'skip' && mounted) {
      await provider.skipOccurrence(_activity.id);
      if (mounted) Navigator.pop(context);
    } else if (choice == 'future' && mounted) {
      await provider.cancelFutureOccurrences(_activity.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final isCancelled = _activity.status == ActivityStatus.cancelled;
    final isSkipped = _activity.status == ActivityStatus.skipped;
    final isReviewed = _activity.status.isReviewed;
    final isActive = _activity.status.isActive;
    final linkedTxCount = _activity.linkedTransactionIds.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Details'),
        backgroundColor: AppColors.darkBg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!isCancelled && !isSkipped)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Activity',
              onPressed: _editActivity,
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Cancel Activity',
            onPressed: _handleDeleteOrCancel,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            _buildStatusHeader(isDark),
            const SizedBox(height: 20),

            // Title
            Text(
              _activity.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                decoration: (isCancelled || isSkipped)
                    ? TextDecoration.lineThrough
                    : null,
              ),
            ),
            const SizedBox(height: 16),

            // Date & Time Card
            _buildInfoCard(
              isDark,
              icon: Icons.calendar_today_outlined,
              title: 'Date & Time',
              content:
                  '${DateFormat('EEEE, MMMM d, yyyy').format(_activity.date)}${_activity.activityTime != null ? ' at ${_activity.activityTime}' : ' (Untimed)'}',
            ),
            const SizedBox(height: 12),

            // Budget Card
            if (_activity.budget != null) ...[
              _buildInfoCard(
                isDark,
                icon: Icons.wallet_outlined,
                title: 'Informational Budget',
                content:
                    'Rp ${PeepMask.fmt(NumberFormat('#,###'), _activity.budget)} (planned amount)',
              ),
              const SizedBox(height: 12),
            ],

            // Recurrence Card
            if (_activity.isRecurring) ...[
              _buildInfoCard(
                isDark,
                icon: Icons.repeat,
                title: 'Recurring Schedule',
                content:
                    'Repeats ${_activity.recurrenceRule?.freq.value ?? 'weekly'}${_activity.isSeriesException ? ' (Modified occurrence)' : ''}',
              ),
              const SizedBox(height: 12),
            ],

            // Note Card
            if (_activity.note != null && _activity.note!.isNotEmpty) ...[
              _buildInfoCard(
                isDark,
                icon: Icons.notes_outlined,
                title: 'Notes',
                content: _activity.note!,
              ),
              const SizedBox(height: 12),
            ],

            // Linked Transactions Card
            _buildLinkedTransactionsSection(isDark),
            const SizedBox(height: 24),

            // Action Buttons
            if (isActive) ...[
              const Text(
                'Activity Follow-up Actions',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Button 1: Record Transaction
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _recordTransaction,
                  icon: const Icon(Icons.add_shopping_cart_outlined, size: 20),
                  label: Text(
                    linkedTxCount > 0
                        ? 'Record Another Expense'
                        : 'Record Expense',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Button 2: Mark all spending recorded (if >= 1 linked)
              if (linkedTxCount > 0) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _completeReview,
                    icon: const Icon(Icons.check_circle_outline, size: 20),
                    label: const Text('Mark All Spending Recorded'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkBg,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Button 3: Confirm No Spending
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _confirmNoSpending,
                  icon: const Icon(Icons.money_off_outlined, size: 20),
                  label: const Text('No Spending on This Activity'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Button 4: Remind Me Later
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton.icon(
                  onPressed: _snoozeReminder,
                  icon: const Icon(Icons.snooze_outlined, size: 20),
                  label: const Text('Remind Me Later (Postpone)'),
                ),
              ),
            ],

            if (isReviewed) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, color: Color(0xFF22C55E)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _activity.status == ActivityStatus.reviewedRecorded
                            ? 'Review complete. Financial spending has been logged.'
                            : 'Review complete. Confirmed zero spending.',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(bool isDark) {
    final (label, color, icon) = switch (_activity.status) {
      ActivityStatus.upcoming => (
        'Upcoming',
        AppColors.darkBg,
        Icons.event_outlined
      ),
      ActivityStatus.awaitingReview => (
        'Awaiting Review',
        const Color(0xFFE6A817),
        Icons.hourglass_bottom_outlined
      ),
      ActivityStatus.reviewedRecorded => (
        'Reviewed — Expenses Recorded',
        const Color(0xFF22C55E),
        Icons.check_circle_outline
      ),
      ActivityStatus.reviewedNoSpend => (
        'Reviewed — No Spending',
        const Color(0xFF6B7280),
        Icons.money_off_outlined
      ),
      ActivityStatus.skipped => ('Skipped', Colors.grey, Icons.skip_next_outlined),
      ActivityStatus.cancelled => (
        'Cancelled',
        Colors.red.shade400,
        Icons.cancel_outlined
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    bool isDark, {
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: isDark ? 0.2 : 0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.darkBg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedTransactionsSection(bool isDark) {
    final ids = _activity.linkedTransactionIds;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withValues(alpha: isDark ? 0.2 : 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_outlined, size: 20, color: AppColors.darkBg),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Associated Financial Records',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.darkBg.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${ids.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            ids.isEmpty
                ? 'No transactions recorded yet for this activity.'
                : '${ids.length} transaction(s) explicitly linked to this activity.',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
