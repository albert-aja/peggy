import 'package:flutter/material.dart';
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

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap:
            onTap ??
            () => TransactionConversationSheet.show(
              context,
              transaction: transaction,
            ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: transaction.isSplit
                    ? Colors.deepPurple.withValues(alpha: 0.2)
                    : category.color.withValues(alpha: 0.2),
                child: transaction.isSplit
                    ? const Icon(Icons.call_split_rounded, color: Colors.deepPurpleAccent)
                    : CategoryIcon(category: category),
              ),
              const SizedBox(width: 10),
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
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            maxLines: 3,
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
                        ] else if (transaction.syncStatus ==
                            SyncStatus.failed) ...[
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
                    if (transaction.description?.trim().isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          transaction.description!.trim(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('MMM dd, yyyy').format(transaction.date),
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                          if (resolvedPocketType != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              key: ValueKey('tx_card_pocket_type_${transaction.id}'),
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: _pocketTypeColor(resolvedPocketType).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _pocketTypeColor(resolvedPocketType).withValues(alpha: 0.3),
                                  width: 0.5,
                                ),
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
                            const SizedBox(width: 6),
                            Tooltip(
                              message: l10n.filterHasReceipt,
                              child: Icon(
                                Icons.receipt_long,
                                key: ValueKey('tx_card_receipt_${transaction.id}'),
                                size: 13,
                                color: Colors.blueGrey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (transaction.tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          children: [
                            for (final tag in transaction.tags.take(3))
                              InkWell(
                                key: ValueKey('tx_tag_$tag'),
                                onTap: onTagTap == null
                                    ? null
                                    : () => onTagTap!(tag),
                                borderRadius: BorderRadius.circular(8),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).primaryColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '#$tag',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (transaction.tags.length > 3)
                              Text(
                                '+${transaction.tags.length - 3}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[500],
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: Text(
                          '${isIncome ? '+' : '-'} ${transaction.amount.toStringAsFixed(0)}',
                          maxLines: 2,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isIncome ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: Text(
                          transaction.isSplit
                              ? 'Split (${transaction.splits!.length})'
                              : category.getName(l10n),
                          maxLines: 2,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: transaction.isSplit
                                ? Colors.deepPurpleAccent
                                : Colors.grey[500],
                            fontSize: 11,
                            fontWeight: transaction.isSplit
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Transaction actions',
                    icon: Icon(
                      Icons.more_vert,
                      color: Colors.grey[400],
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
            ],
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
