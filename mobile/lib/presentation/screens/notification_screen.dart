import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/utils/undo_snackbar.dart';
import 'package:peggy/data/models/notification_model.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';
import 'package:peggy/presentation/screens/contacts_screen.dart';
import 'package:peggy/presentation/screens/pocket_screen.dart';
import 'package:peggy/domain/services/notification_preferences_service.dart';
import 'package:peggy/presentation/widgets/snooze_digest_modal_sheet.dart';
import 'package:provider/provider.dart';

/// Screen displaying the Notification Center with category filters, unread status, and actions.
class NotificationScreen extends StatefulWidget {
  final bool autoFetch;

  const NotificationScreen({super.key, this.autoFetch = true});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final List<_CategoryFilter> _filters = const [
    _CategoryFilter(key: 'ALL', label: 'All', icon: Icons.inbox_outlined),
    _CategoryFilter(
      key: 'TRANSACTION',
      label: 'Transfers',
      icon: Icons.receipt_long_outlined,
    ),
    _CategoryFilter(
      key: 'BUDGET',
      label: 'Budgets',
      icon: Icons.pie_chart_outline,
    ),
    _CategoryFilter(
      key: 'SOCIAL',
      label: 'Social & Pockets',
      icon: Icons.people_outline,
    ),
    _CategoryFilter(key: 'MARKET', label: 'Market', icon: Icons.show_chart),
    _CategoryFilter(key: 'SYSTEM', label: 'System', icon: Icons.info_outline),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.autoFetch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<NotificationProvider>().fetchNotifications();
        }
      });
    }
  }

  void _handleNotificationAction(NotificationItem item) {
    context.read<NotificationProvider>().markAsRead(item.id);

    final refType = item.referenceType?.toUpperCase();
    final notifType = item.notificationType.toUpperCase();
    final cat = item.category.toUpperCase();

    if (refType == 'SNOOZE_DIGEST' || notifType == 'SNOOZE_DIGEST') {
      SnoozeDigestModalSheet.show(context);
    } else if (refType == 'POCKET' || cat == 'POCKET') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PocketScreen()),
      );
    } else if (refType == 'CONTACT' || cat == 'SOCIAL') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ContactsScreen()),
      );
    } else if (cat == 'BUDGET') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BudgetGoalScreen()),
      );
    }
  }

  Future<void> _showSettingsSheet() async {
    final prefs = NotificationPreferencesService();
    await prefs.load();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          void refresh() => setSheet(() {});
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Notification Settings',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Do Not Disturb',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<DndMode>(
                    segments: [
                      for (final m in DndMode.values)
                        ButtonSegment(value: m, label: Text(m.label)),
                    ],
                    selected: {prefs.dndMode.value},
                    onSelectionChanged: (s) async {
                      await prefs.setDndMode(s.first);
                      refresh();
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    prefs.dndMode.value == DndMode.silent
                        ? 'No alerts. Everything still lands in this center.'
                        : prefs.dndMode.value == DndMode.priority
                        ? 'Only high-priority alerts will notify you.'
                        : 'All alerts notify you.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.grey600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tone / Mood',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<NotificationMood>(
                    segments: [
                      for (final m in NotificationMood.values)
                        ButtonSegment(value: m, label: Text(m.label)),
                    ],
                    selected: {prefs.mood.value},
                    onSelectionChanged: (s) async {
                      await prefs.setMood(s.first);
                      refresh();
                    },
                  ),
                  const Divider(height: 28),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('FX rate alerts'),
                    subtitle: Text(
                      'Notify on moves ≥ ${prefs.fxThresholdPercent.toStringAsFixed(1)}%',
                    ),
                    value: prefs.fxAlertsEnabled,
                    onChanged: (v) async {
                      await prefs.setFxAlertsEnabled(v);
                      refresh();
                    },
                  ),
                  Slider(
                    min: 0.5,
                    max: 10,
                    divisions: 19,
                    value: prefs.fxThresholdPercent.clamp(0.5, 10.0),
                    label: '${prefs.fxThresholdPercent.toStringAsFixed(1)}%',
                    onChanged: prefs.fxAlertsEnabled
                        ? (v) async {
                            await prefs.setFxThresholdPercent(v);
                            refresh();
                          }
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Price spike alerts'),
                    subtitle: Text(
                      'Notify on rises ≥ ${prefs.priceSpikePercent.toStringAsFixed(1)}%',
                    ),
                    value: prefs.priceAlertsEnabled,
                    onChanged: (v) async {
                      await prefs.setPriceAlertsEnabled(v);
                      refresh();
                    },
                  ),
                  Slider(
                    min: 1,
                    max: 20,
                    divisions: 19,
                    value: prefs.priceSpikePercent.clamp(1.0, 20.0),
                    label: '${prefs.priceSpikePercent.toStringAsFixed(1)}%',
                    onChanged: prefs.priceAlertsEnabled
                        ? (v) async {
                            await prefs.setPriceSpikePercent(v);
                            refresh();
                          }
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, _) {
        final notifications = provider.filteredNotifications;
        final unreadTotal = provider.unreadCount;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              if (unreadTotal > 0)
                TextButton.icon(
                  onPressed: () => provider.markAllAsRead(),
                  icon: const Icon(
                    Icons.done_all,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  label: const Text(
                    'Mark all read',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Notification settings',
                icon: const Icon(Icons.tune),
                onPressed: _showSettingsSheet,
              ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: () => provider.fetchNotifications(),
              ),
            ],
          ),
          body: Column(
            children: [
              // Category filter bar
              _buildCategoryBar(provider),

              // Content body
              Expanded(
                child: provider.isLoading && notifications.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : provider.errorMessage != null && notifications.isEmpty
                    ? _buildErrorView(provider)
                    : notifications.isEmpty
                    ? _buildEmptyState(provider.selectedCategory)
                    : RefreshIndicator(
                        onRefresh: () => provider.fetchNotifications(),
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          itemCount: notifications.length,
                          itemBuilder: (ctx, idx) {
                            final item = notifications[idx];
                            return _buildNotificationCard(item, provider);
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryBar(NotificationProvider provider) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.grey200)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, idx) {
          final filter = _filters[idx];
          final isSelected = provider.selectedCategory == filter.key;
          final unreadInCategory = provider.unreadCountForCategory(filter.key);

          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => provider.setCategory(filter.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.darkBg : AppColors.grey100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.darkBg : AppColors.grey300,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    filter.icon,
                    size: 16,
                    color: isSelected ? AppColors.accent : AppColors.grey700,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    filter.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected ? AppColors.white : AppColors.grey700,
                    ),
                  ),
                  if (unreadInCategory > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.accent
                            : AppColors.grey300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unreadInCategory',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.darkBg
                              : AppColors.grey700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(
    NotificationItem item,
    NotificationProvider provider,
  ) {
    final isUnread = !item.isRead;
    final isUrgent = item.priority == 'HIGH' || item.priority == 'URGENT';

    return Dismissible(
      key: Key('notif_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppColors.grey600,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Dismiss', style: TextStyle(color: Colors.white)),
            SizedBox(width: 8),
            Icon(Icons.visibility_off_outlined, color: Colors.white),
          ],
        ),
      ),
      onDismissed: (_) {
        provider.dismissForSession(item);
        showUndoSnackBar(
          context: context,
          message: 'Notification dismissed',
          onUndo: () => provider.undoSessionDismiss(item.id),
        );
      },
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        color: isUnread ? AppColors.accent.withOpacity(0.06) : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isUnread
                ? AppColors.accent.withOpacity(0.4)
                : AppColors.grey200,
            width: isUnread ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _handleNotificationAction(item),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Avatar with unread indicator
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: item.notificationType == 'SNOOZE_DIGEST'
                          ? const Color(0xFFFEF3C7)
                          : item.categoryColor.withOpacity(0.12),
                      child: Icon(
                        item.notificationType == 'SNOOZE_DIGEST'
                            ? Icons.wb_sunny_rounded
                            : item.categoryIcon,
                        color: item.notificationType == 'SNOOZE_DIGEST'
                            ? const Color(0xFFD97706)
                            : item.categoryColor,
                        size: 20,
                      ),
                    ),
                    if (isUnread)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),

                // Main body
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Category badge, priority, time
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: item.categoryColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.category,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: item.categoryColor,
                              ),
                            ),
                          ),
                          if (isUrgent) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.expenseRed,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'URGENT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),
                          Text(
                            item.timeAgo,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.grey600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Title
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isUnread
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: AppColors.darkBg,
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Content description
                      Text(
                        item.content,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.grey700,
                          height: 1.3,
                        ),
                      ),

                      // Interactive action button if applicable
                      if (_hasActionButton(item)) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            onTap: () => _handleNotificationAction(item),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _actionButtonLabel(item),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkBg,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward,
                                  size: 14,
                                  color: AppColors.darkBg,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Trailing 3-dots popup
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert,
                    size: 18,
                    color: AppColors.grey500,
                  ),
                  padding: EdgeInsets.zero,
                  onSelected: (val) {
                    if (val == 'read') {
                      provider.markAsRead(item.id);
                    } else if (val == 'delete') {
                      provider.deleteNotification(item.id);
                    }
                  },
                  itemBuilder: (ctx) => [
                    if (isUnread)
                      const PopupMenuItem(
                        value: 'read',
                        child: Row(
                          children: [
                            Icon(Icons.check, size: 16),
                            SizedBox(width: 8),
                            Text('Mark as read'),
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
                            color: AppColors.expenseRed,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Delete',
                            style: TextStyle(color: AppColors.expenseRed),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _hasActionButton(NotificationItem item) {
    final refType = item.referenceType?.toUpperCase();
    final notifType = item.notificationType.toUpperCase();
    final cat = item.category.toUpperCase();
    return refType == 'SNOOZE_DIGEST' ||
        notifType == 'SNOOZE_DIGEST' ||
        refType == 'POCKET' ||
        cat == 'POCKET' ||
        cat == 'SOCIAL' ||
        cat == 'BUDGET';
  }

  String _actionButtonLabel(NotificationItem item) {
    final refType = item.referenceType?.toUpperCase();
    final notifType = item.notificationType.toUpperCase();
    final cat = item.category.toUpperCase();
    if (refType == 'SNOOZE_DIGEST' || notifType == 'SNOOZE_DIGEST') {
      return 'Review Snooze Digest';
    }
    if (refType == 'POCKET' || cat == 'POCKET') return 'Open Shared Pocket';
    if (cat == 'SOCIAL') return 'View Contacts';
    if (cat == 'BUDGET') return 'Check Budgets';
    return 'View Details';
  }

  Widget _buildEmptyState(String currentCategory) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_outlined,
                size: 56,
                color: AppColors.grey500,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'All Caught Up!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBg,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              currentCategory == 'ALL'
                  ? 'No notifications right now. Activity and financial alerts will appear here.'
                  : 'No alerts in this category.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.grey600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(NotificationProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.expenseRed,
            ),
            const SizedBox(height: 12),
            Text(
              provider.errorMessage ?? 'Failed to load notifications',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => provider.fetchNotifications(),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilter {
  final String key;
  final String label;
  final IconData icon;

  const _CategoryFilter({
    required this.key,
    required this.label,
    required this.icon,
  });
}
