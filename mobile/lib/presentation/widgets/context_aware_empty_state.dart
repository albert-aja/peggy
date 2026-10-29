import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';

/// Actionable, state-specific empty view designed for rich contextual feedback.
///
/// Provides dedicated presets for:
/// - Newly declared pockets ("Record First Expense")
/// - Filtered transaction lists with zero matches ("Clear Active Filters")
/// - Inactive calendar periods ("Expand Date Horizon")
class ContextAwareEmptyState extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final Color? iconBackgroundColor;
  final String? badgeText;
  final Color? badgeColor;
  final String title;
  final String subtitle;
  final String primaryButtonLabel;
  final IconData? primaryButtonIcon;
  final VoidCallback? onPrimaryPressed;
  final Key? primaryButtonKey;
  final String? secondaryButtonLabel;
  final IconData? secondaryButtonIcon;
  final VoidCallback? onSecondaryPressed;
  final Key? secondaryButtonKey;
  final bool compact;

  const ContextAwareEmptyState({
    super.key,
    required this.icon,
    this.iconColor,
    this.iconBackgroundColor,
    this.badgeText,
    this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.primaryButtonLabel,
    this.primaryButtonIcon,
    this.onPrimaryPressed,
    this.primaryButtonKey,
    this.secondaryButtonLabel,
    this.secondaryButtonIcon,
    this.onSecondaryPressed,
    this.secondaryButtonKey,
    this.compact = false,
  });

  /// Preset for newly declared or empty pockets prompting the user to record their first expense.
  factory ContextAwareEmptyState.newPocket({
    Key? key,
    required VoidCallback onRecordExpense,
    VoidCallback? onAddIncome,
    String? pocketName,
    Key? primaryButtonKey,
    Key? secondaryButtonKey,
  }) {
    return ContextAwareEmptyState(
      key: key,
      icon: Icons.account_balance_wallet_outlined,
      iconColor: AppColors.incomeGreen,
      iconBackgroundColor: AppColors.incomeGreen.withValues(alpha: 0.12),
      badgeText: 'Newly Declared Pocket',
      badgeColor: AppColors.incomeGreen,
      title: 'Record First Expense',
      subtitle: pocketName != null && pocketName.isNotEmpty
          ? 'Pocket "$pocketName" is ready with zero transactions. Log your first expense or allocation to activate ledger tracking.'
          : 'This pocket is newly declared with no transactions yet. Log your first expense or allocation to activate ledger tracking.',
      primaryButtonLabel: 'Record First Expense',
      primaryButtonIcon: Icons.add_circle_outline_rounded,
      onPrimaryPressed: onRecordExpense,
      primaryButtonKey: primaryButtonKey ?? const ValueKey('empty_record_first_expense_button'),
      secondaryButtonLabel: onAddIncome != null ? 'Record Initial Inflow' : null,
      secondaryButtonIcon: onAddIncome != null ? Icons.savings_outlined : null,
      onSecondaryPressed: onAddIncome,
      secondaryButtonKey: secondaryButtonKey ?? const ValueKey('empty_record_inflow_button'),
    );
  }

  /// Preset for zero-match search queries or active filters with a 1-tap reset button.
  factory ContextAwareEmptyState.noFilterResults({
    Key? key,
    required VoidCallback onClearFilters,
    int? activeFilterCount,
    String? searchQuery,
    Key? primaryButtonKey,
    VoidCallback? onAddTransaction,
  }) {
    final bool hasQuery = searchQuery != null && searchQuery.trim().isNotEmpty;
    final String subText = (activeFilterCount != null && activeFilterCount > 0)
        ? 'No transactions match the $activeFilterCount active ${activeFilterCount == 1 ? 'filter' : 'filters'}. Clear active filters to restore your transaction feed.'
        : (hasQuery
            ? 'No transactions found matching "$searchQuery". Clear filters and query to view all entries.'
            : 'No transactions match the active criteria. Clear filters to view your transaction ledger.');

    return ContextAwareEmptyState(
      key: key,
      icon: Icons.filter_alt_off_outlined,
      iconColor: Colors.amber.shade700,
      iconBackgroundColor: Colors.amber.withValues(alpha: 0.12),
      badgeText: (activeFilterCount != null && activeFilterCount > 0)
          ? '$activeFilterCount Filter${activeFilterCount == 1 ? '' : 's'} Active'
          : (hasQuery ? 'Query: $searchQuery' : 'Zero Filter Matches'),
      badgeColor: Colors.amber.shade700,
      title: 'Clear Active Filters',
      subtitle: subText,
      primaryButtonLabel: 'Clear Active Filters',
      primaryButtonIcon: Icons.filter_list_off_rounded,
      onPrimaryPressed: onClearFilters,
      primaryButtonKey: primaryButtonKey ?? const ValueKey('empty_clear_active_filters_button'),
      secondaryButtonLabel: onAddTransaction != null ? 'Add Transaction' : null,
      secondaryButtonIcon: onAddTransaction != null ? Icons.add : null,
      onSecondaryPressed: onAddTransaction,
      secondaryButtonKey: const ValueKey('empty_filter_add_transaction_button'),
    );
  }

  /// Preset for inactive calendar periods with a 1-tap horizon expansion button.
  factory ContextAwareEmptyState.inactiveCalendar({
    Key? key,
    required VoidCallback onExpandHorizon,
    VoidCallback? onPlanEvent,
    String? dateDescription,
    String? eventTypeLabel,
    Key? primaryButtonKey,
    Key? secondaryButtonKey,
  }) {
    final typeLabel = eventTypeLabel ?? 'obligations';
    return ContextAwareEmptyState(
      key: key,
      icon: Icons.date_range_outlined,
      iconColor: AppColors.accent,
      iconBackgroundColor: AppColors.accent.withValues(alpha: 0.15),
      badgeText: 'Inactive Date Horizon',
      badgeColor: AppColors.accent,
      title: 'Expand Date Horizon',
      subtitle: dateDescription != null
          ? 'No $typeLabel scheduled for $dateDescription. Tap below to expand your view and jump to the nearest upcoming scheduled entries.'
          : 'No $typeLabel scheduled in this view. Tap below to expand your view and jump to the nearest upcoming scheduled entries.',
      primaryButtonLabel: 'Expand Date Horizon',
      primaryButtonIcon: Icons.travel_explore_rounded,
      onPrimaryPressed: onExpandHorizon,
      primaryButtonKey: primaryButtonKey ?? const ValueKey('empty_expand_date_horizon_button'),
      secondaryButtonLabel: onPlanEvent != null ? 'Plan ${eventTypeLabel ?? 'Obligation'}' : null,
      secondaryButtonIcon: onPlanEvent != null ? Icons.add : null,
      onSecondaryPressed: onPlanEvent,
      secondaryButtonKey: secondaryButtonKey ?? const ValueKey('empty_plan_event_button'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final resolvedIconColor = iconColor ?? theme.colorScheme.primary;
    final resolvedIconBg = iconBackgroundColor ??
        resolvedIconColor.withValues(alpha: isDark ? 0.2 : 0.1);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 28,
          vertical: compact ? 16 : 32,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Circular icon container with soft aura
            Container(
              width: compact ? 52 : 72,
              height: compact ? 52 : 72,
              decoration: BoxDecoration(
                color: resolvedIconBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: resolvedIconColor.withValues(alpha: 0.28),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: resolvedIconColor.withValues(alpha: 0.10),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: compact ? 26 : 36,
                color: resolvedIconColor,
              ),
            ),
            const SizedBox(height: 16),

            // Context badge chip
            if (badgeText != null && badgeText!.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (badgeColor ?? resolvedIconColor).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (badgeColor ?? resolvedIconColor).withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  badgeText!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: badgeColor ?? resolvedIconColor,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // State title
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: compact ? 15 : 17,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 8),

            // Descriptive, actionable guidance subtitle
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),

            // Primary 1-tap resolution button
            ElevatedButton.icon(
              key: primaryButtonKey,
              onPressed: onPrimaryPressed,
              icon: primaryButtonIcon != null
                  ? Icon(primaryButtonIcon, size: 18)
                  : const SizedBox.shrink(),
              label: Text(
                primaryButtonLabel,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? AppColors.darkBg : theme.primaryColor,
                foregroundColor: Colors.white,
                elevation: 1,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 16 : 20,
                  vertical: compact ? 10 : 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: AppColors.accent.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
              ),
            ),

            // Optional secondary button
            if (secondaryButtonLabel != null && onSecondaryPressed != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: secondaryButtonKey,
                onPressed: onSecondaryPressed,
                icon: secondaryButtonIcon != null
                    ? Icon(secondaryButtonIcon, size: 16)
                    : const SizedBox.shrink(),
                label: Text(
                  secondaryButtonLabel!,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[300] : Colors.grey[800],
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  side: BorderSide(
                    color: isDark ? Colors.white24 : Colors.grey[300]!,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
