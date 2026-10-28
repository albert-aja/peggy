import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/services/payday_proximity_service.dart';

/// Modal bottom sheet providing pre-payday cash budgeting intelligence,
/// safe daily spend run rate, weekend shift advisories, and 1-tap jump to payday.
class PaydayBudgetingSheet extends StatelessWidget {
  final PaydayProximityInfo proximity;
  final ValueChanged<DateTime>? onJumpToPayday;

  const PaydayBudgetingSheet({
    super.key,
    required this.proximity,
    this.onJumpToPayday,
  });

  /// Displays the pre-payday cash budgeting sheet.
  static Future<void> show(
    BuildContext context, {
    required PaydayProximityInfo proximity,
    ValueChanged<DateTime>? onJumpToPayday,
  }) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaydayBudgetingSheet(
        proximity: proximity,
        onJumpToPayday: onJumpToPayday,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = proximity.getUrgencyColor(isDark);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF162024) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.black.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  proximity.isToday
                      ? Icons.celebration_rounded
                      : (proximity.isEarlyPayday
                          ? Icons.bolt_rounded
                          : Icons.account_balance_wallet_rounded),
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pre-Payday Cash Budgeting',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      proximity.pillLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                color: isDark ? Colors.white60 : Colors.black54,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Early Payday Weekend Shift Alert
          if (proximity.isEarlyPayday) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: isDark ? 0.15 : 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.amber.withValues(alpha: isDark ? 0.4 : 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: Colors.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Weekend Shift: Scheduled 25th falls on a weekend (${DateFormat('EEEE').format(proximity.originalScheduledDate)}). Indonesian banking payroll typically deposits salary early on Friday, ${DateFormat('MMM d').format(proximity.paydayDate)}.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Card 1: Anticipated Inflow & Date Info
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2B30) : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  label: 'Anticipated Inflow Date',
                  value: proximity.formattedPaydayDate,
                  isDark: isDark,
                  icon: Icons.calendar_today_rounded,
                ),
                const Divider(height: 16),
                _buildInfoRow(
                  label: 'Salary Inflow Nominal',
                  value: proximity.formattedSalaryNominal,
                  isDark: isDark,
                  icon: Icons.payments_rounded,
                  valueColor: const Color(0xFF10B981),
                  valueBold: true,
                ),
                if (proximity.obligationTitle != null) ...[
                  const Divider(height: 16),
                  _buildInfoRow(
                    label: 'Source Entry',
                    value: proximity.obligationTitle!,
                    isDark: isDark,
                    icon: Icons.bookmark_border_rounded,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Card 2: Safe Daily Runway (if safeToSpend is known)
          if (proximity.safeToSpendBuffer != null &&
              proximity.safeToSpendBuffer! > 0) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2B30) : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.speed_rounded,
                            size: 16,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Safe Daily Spend Run Rate',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        proximity.formattedDailyRunRate,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dividing remaining uncommitted liquid funds (Rp ${PeepMask.fmt(NumberFormat('#,##0', 'id_ID'), proximity.safeToSpendBuffer!.round())}) across the remaining ${proximity.daysRemaining > 0 ? proximity.daysRemaining : 1} day(s) until your anticipated salary arrives.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Guidance Message depending on urgency
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.12 : 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  proximity.isCashCrunchWindow
                      ? Icons.warning_amber_rounded
                      : Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    proximity.isToday
                        ? 'Payday is here! Remember to sweep allocations into your Emergency Fund (20%) and Investment envelopes before discretionary spending.'
                        : (proximity.isCashCrunchWindow
                            ? 'Cash crunch warning: Pre-payday liquidity is at its monthly low. Delay non-critical purchases until payroll deposits.'
                            : 'Maintain healthy budgeting discipline to ensure adequate safe-to-spend buffer until payday arrives.'),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(
                      color: isDark ? Colors.white24 : Colors.black12,
                    ),
                  ),
                  child: Text(
                    'Close',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  key: const ValueKey('jump_to_payday_button'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onJumpToPayday?.call(proximity.paydayDate);
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('Jump to Payday Date'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.accent : AppColors.darkBg,
                    foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
    required bool isDark,
    required IconData icon,
    Color? valueColor,
    bool valueBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: isDark ? Colors.white60 : Colors.black45,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: valueBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? (isDark ? Colors.white : Colors.black87),
          ),
        ),
      ],
    );
  }
}
