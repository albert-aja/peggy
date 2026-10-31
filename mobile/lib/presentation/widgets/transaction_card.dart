import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:intl/intl.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/presentation/widgets/transaction_conversation_sheet.dart';

class TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onDuplicate;
  final ValueChanged<String>? onTagTap;
  final PocketType? pocketType;

  const TransactionCard({
    super.key,
    required this.transaction,
    this.onTap,
    this.onDelete,
    this.onDuplicate,
    this.onTagTap,
    this.pocketType,
  });

  @override
  Widget build(BuildContext context) {
    final category = CategoryManager.getCategoryById(transaction.category);
    final isIncome = transaction.type == TransactionType.income;
    final l10n = AppLocalizations.of(context)!;
    final resolvedPocketType = pocketType ??
        (transaction.pocketId != null
            ? PocketService().getPocketById(transaction.pocketId.toString())?.type
            : null);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ??
              () => TransactionConversationSheet.show(
                    context,
                    transaction: transaction,
                  ),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Minimalist category / merchant rounded icon tile
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: transaction.isSplit
                        ? const Color(0xFFEDE9FE)
                        : category.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: transaction.isSplit
                        ? const Icon(
                            Icons.call_split_rounded,
                            color: Color(0xFF7C3AED),
                            size: 22,
                          )
                        : CategoryIcon(category: category, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                // Transaction Details (Title, Description, Pocket Tag)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              transaction.title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (transaction.syncStatus == SyncStatus.pending) ...[
                            const SizedBox(width: 4),
                            Tooltip(
                              message: 'Pending synchronization',
                              child: Icon(
                                Icons.schedule,
                                size: 14,
                                color: Colors.orange[700],
                              ),
                            ),
                          ] else if (transaction.syncStatus == SyncStatus.failed) ...[
                            const SizedBox(width: 4),
                            Tooltip(
                              message: 'Sync issue',
                              child: Icon(
                                Icons.error_outline,
                                size: 14,
                                color: Colors.red[700],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (transaction.description?.trim().isNotEmpty == true)
                                  ? transaction.description!.trim()
                                  : DateFormat('MMM dd, yyyy').format(transaction.date),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          if (resolvedPocketType != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              key: ValueKey('tx_card_pocket_type_${transaction.id}'),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _pocketTypeColor(resolvedPocketType).withOpacity(0.08),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _pocketTypeIcon(resolvedPocketType),
                                    size: 11,
                                    color: _pocketTypeColor(resolvedPocketType),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _pocketTypeLabel(resolvedPocketType, l10n),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: _pocketTypeColor(resolvedPocketType),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (transaction.hasReceipt) ...[
                            const SizedBox(width: 5),
                            Tooltip(
                              message: l10n.filterHasReceipt,
                              child: Icon(
                                Icons.receipt_long_rounded,
                                key: ValueKey('tx_card_receipt_${transaction.id}'),
                                size: 14,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (transaction.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            children: [
                              for (final tag in transaction.tags.take(3))
                                InkWell(
                                  key: ValueKey('tx_tag_$tag'),
                                  onTap: onTagTap == null ? null : () => onTagTap!(tag),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '#$tag',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              if (transaction.tags.length > 3)
                                Text(
                                  '+${transaction.tags.length - 3}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Right Nominal Amount & Secondary Info
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'} ${transaction.amount.toStringAsFixed(0)}',
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: isIncome ? AppColors.incomeGreen : AppColors.expenseRed,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      transaction.isSplit
                          ? 'Split (${transaction.splits!.length})'
                          : category.getName(l10n),
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: transaction.isSplit
                            ? const Color(0xFF7C3AED)
                            : AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: transaction.isSplit
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                // Action Dropdown
                PopupMenuButton<String>(
                  tooltip: 'Transaction actions',
                  icon: const Icon(
                    Icons.more_vert,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                  onSelected: (v) {
                    if (v == 'conversation') {
                      TransactionConversationSheet.show(
                        context,
                        transaction: transaction,
                      );
                    }
                    if (v == 'edit') onTap?.call();
                    if (v == 'duplicate') onDuplicate?.call();
                    if (v == 'delete') onDelete?.call();
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'conversation',
                      child: Row(
                        children: [
                          Icon(Icons.chat_bubble_outline, size: 18),
                          SizedBox(width: 8),
                          Text('Discussion & Reactions'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit, size: 18),
                          const SizedBox(width: 8),
                          Text(l10n.edit),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'duplicate',
                      child: Row(
                        children: [
                          const Icon(Icons.copy, size: 18),
                          const SizedBox(width: 8),
                          Text(l10n.duplicate),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.delete,
                            style: const TextStyle(color: Colors.red),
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

  static IconData _pocketTypeIcon(PocketType type) {
    switch (type) {
      case PocketType.cash:
        return Icons.payments_outlined;
      case PocketType.bank:
        return Icons.account_balance;
      case PocketType.ewallet:
        return Icons.smartphone;
    }
  }

  static Color _pocketTypeColor(PocketType type) {
    switch (type) {
      case PocketType.cash:
        return const Color(0xFF059669);
      case PocketType.bank:
        return const Color(0xFF2563EB);
      case PocketType.ewallet:
        return const Color(0xFF7C3AED);
    }
  }

  static String _pocketTypeLabel(PocketType type, AppLocalizations l10n) {
    switch (type) {
      case PocketType.cash:
        return l10n.pocketTypeCash;
      case PocketType.bank:
        return l10n.pocketTypeBank;
      case PocketType.ewallet:
        return l10n.pocketTypeEwallet;
    }
  }
}
