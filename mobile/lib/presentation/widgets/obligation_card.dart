import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/financial_obligation.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

/// Card widget for a single financial obligation in the calendar agenda.
class ObligationCard extends StatelessWidget {
  final FinancialObligation obligation;
  final VoidCallback? onSettle;
  final VoidCallback? onSkip;
  final VoidCallback? onSnooze;
  final VoidCallback? onUnsnooze;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const ObligationCard({
    super.key,
    required this.obligation,
    this.onSettle,
    this.onSkip,
    this.onSnooze,
    this.onUnsnooze,
    this.onDelete,
    this.onTap,
  });

  String _fmt(double val) {
    return PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), val.abs().round());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final typeColor = obligation.type.color;
    final isFulfilled = obligation.isFulfilled;
    final isSkipped = obligation.isSkipped;
    final isSnoozed = obligation.isSnoozed;
    final isOverdue = obligation.isOverdueAt(DateTime.now());
    final isDueToday = obligation.isDueOn(DateTime.now());

    final amountPrefix = obligation.isInflow ? '+' : '-';
    final amountColor = obligation.isInflow
        ? const Color(0xFF10B981)
        : (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626));

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2A2F) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFulfilled
                ? const Color(0xFF10B981).withValues(alpha: 0.3)
                : (isOverdue
                      ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                      : (isSnoozed
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                            : typeColor.withValues(
                                alpha: isDark ? 0.35 : 0.2,
                              ))),
            width: (isOverdue || isSnoozed) ? 1.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type Icon Avatar
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: isDark ? 0.2 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      obligation.type.icon,
                      size: 20,
                      color: typeColor,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Title + Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            // Type Tag
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: typeColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                obligation.type.label.toUpperCase(),
                                style: TextStyle(
                                  color: typeColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            // Overdue, Due Today, or Snoozed badge
                            if (isOverdue && !isFulfilled)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFEF4444,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'OVERDUE',
                                  style: TextStyle(
                                    color: Color(0xFFEF4444),
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else if (isDueToday && !isFulfilled && !isSkipped && !obligation.isCancelled)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFF59E0B,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'DUE TODAY',
                                  style: TextStyle(
                                    color: Color(0xFFF59E0B),
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            if (obligation.status == ObligationStatus.paused ||
                                obligation.status == ObligationStatus.expired)
                              _MiniChip(
                                icon: Icons.pause_circle_outline,
                                label: obligation.status == ObligationStatus.paused
                                    ? AppLocalizations.of(context)!.billsPaused
                                    : AppLocalizations.of(context)!.billsExpired,
                              ),
                            if (isSnoozed && !isFulfilled && !isSkipped && !obligation.isCancelled) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFF59E0B,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(
                                      Icons.snooze,
                                      size: 9,
                                      color: Color(0xFFF59E0B),
                                    ),
                                    SizedBox(width: 2),
                                    Text(
                                      'SNOOZED',
                                      style: TextStyle(
                                        color: Color(0xFFF59E0B),
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Title
                        Text(
                          obligation.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            decoration: isSkipped
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const SizedBox(height: 4),
                        // Subtitle info chips
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          children: [
                            if (obligation.pocketName != null &&
                                obligation.pocketName!.isNotEmpty)
                              _MiniChip(
                                icon: Icons.account_balance_wallet_outlined,
                                label: obligation.pocketName!,
                              ),
                            if (obligation.institutionName != null &&
                                obligation.institutionName!.isNotEmpty)
                              _MiniChip(
                                icon: Icons.storefront_outlined,
                                label: obligation.institutionName!,
                              ),
                            if (obligation.isRecurring)
                              const _MiniChip(
                                icon: Icons.sync,
                                label: 'Recurring',
                              ),
                            if (obligation.isEstimated)
                              const _MiniChip(
                                icon: Icons.help_outline,
                                label: 'Est.',
                              ),
                            if (obligation.originalDueDate != null)
                              _MiniChip(
                                icon: Icons.schedule,
                                label: 'Orig: ${obligation.originalDueDate}',
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Amount column
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: Text(
                          '$amountPrefix Rp ${_fmt(obligation.amount)}',
                          maxLines: 2,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSkipped ? Colors.grey : amountColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            decoration: isSkipped
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),

                      // More action popover
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        tooltip: 'Obligation actions',
                        icon: const Icon(
                          Icons.more_vert,
                          size: 18,
                          color: Colors.grey,
                        ),
                        onSelected: (val) {
                          if (val == 'settle') {
                            onSettle?.call();
                          } else if (val == 'snooze') {
                            onSnooze?.call();
                          } else if (val == 'unsnooze') {
                            onUnsnooze?.call();
                          } else if (val == 'skip') {
                            onSkip?.call();
                          } else if (val == 'delete') {
                            onDelete?.call();
                          }
                        },
                        itemBuilder: (ctx) => [
                          if (!isFulfilled && !isSkipped && !obligation.isCancelled)
                            PopupMenuItem(
                              value: 'settle',
                              child: Row(
                                children: [
                                  Icon(
                                    obligation.isInflow
                                        ? Icons.file_download_done
                                        : Icons.payment,
                                    size: 16,
                                    color: AppColors.accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    obligation.isInflow
                                        ? 'Mark as Received'
                                        : 'Settle & Record Tx',
                                  ),
                                ],
                              ),
                            ),
                          if (!isFulfilled && !isSkipped)
                            const PopupMenuItem(
                              value: 'snooze',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.snooze,
                                    size: 16,
                                    color: Colors.amber,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Snooze occurrence...'),
                                ],
                              ),
                            ),
                          if (isSnoozed && !isFulfilled && !isSkipped && !obligation.isCancelled)
                            const PopupMenuItem(
                              value: 'unsnooze',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.restore,
                                    size: 16,
                                    color: Colors.blueGrey,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Cancel snooze (Restore date)'),
                                ],
                              ),
                            ),
                          if (!isFulfilled && !isSkipped)
                            const PopupMenuItem(
                              value: 'skip',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.skip_next,
                                    size: 16,
                                    color: Colors.grey,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Skip this occurrence'),
                                ],
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 16,
                                  color: Colors.red,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Delete obligation',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              // Bottom action row: Quick 1-tap "Settle & Record"
              if (!isFulfilled && !isSkipped) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Due ${DateFormat('MMM d').format(obligation.date)}${obligation.dueTime != null ? ' at ${obligation.dueTime}' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ),
                    Flexible(
                      child: TextButton.icon(
                        onPressed: onSettle,
                        icon: Icon(
                          obligation.isInflow
                              ? Icons.download_done
                              : Icons.check_circle_outline,
                        ),
                        label: Text(
                          obligation.isInflow
                              ? 'Record Receipt'
                              : 'Settle & Pay',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: Colors.white,
                          backgroundColor: AppColors.darkBg,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (isFulfilled) ...[
                const SizedBox(height: 8),
                Row(
                  children: const [
                    Icon(
                      Icons.check_circle,
                      size: 13,
                      color: Color(0xFF10B981),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Settled & recorded in transactions',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: Colors.grey[600]),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
