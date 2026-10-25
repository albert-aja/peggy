import 'package:flutter/material.dart';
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

  const TransactionCard({
    super.key,
    required this.transaction,
    this.onTap,
    this.onDelete,
    this.onDuplicate,
  });

  @override
  Widget build(BuildContext context) {
    final category = CategoryManager.getCategoryById(transaction.category);
    final isIncome = transaction.type == TransactionType.income;
    final l10n = AppLocalizations.of(context)!;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: transaction.isSplit
              ? Colors.deepPurple.withValues(alpha: 0.2)
              : category.color.withValues(alpha: 0.2),
          child: Icon(
            transaction.isSplit ? Icons.call_split_rounded : category.icon,
            color: transaction.isSplit ? Colors.deepPurpleAccent : category.color,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                transaction.title,
                style: const TextStyle(fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (transaction.syncStatus == SyncStatus.pending) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: 'Pending synchronization',
                child: Icon(Icons.schedule, size: 14, color: Colors.orange[700]),
              ),
            ] else if (transaction.syncStatus == SyncStatus.failed) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: 'Sync issue',
                child: Icon(Icons.error_outline, size: 14, color: Colors.red[700]),
              ),
            ],
          ],
        ),
        subtitle: Text(
          DateFormat('MMM dd, yyyy').format(transaction.date),
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncome ? '+' : '-'} ${transaction.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isIncome ? Colors.green : Colors.red,
                  ),
                ),
                Text(
                  transaction.isSplit
                      ? 'Split (${transaction.splits!.length})'
                      : category.getName(l10n),
                  style: TextStyle(
                    color: transaction.isSplit ? Colors.deepPurpleAccent : Colors.grey[500],
                    fontSize: 11,
                    fontWeight: transaction.isSplit ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline, color: Colors.grey, size: 18),
              tooltip: 'Transaction Discussion & Reactions',
              onPressed: () => TransactionConversationSheet.show(context, transaction: transaction),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.grey[400], size: 18),
              onSelected: (v) {
                if (v == 'conversation') {
                  TransactionConversationSheet.show(context, transaction: transaction);
                }
                if (v == 'edit') onTap?.call();
                if (v == 'duplicate') onDuplicate?.call();
                if (v == 'delete') onDelete?.call();
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: 'conversation',
                  child: Row(children: [
                    Icon(Icons.chat_bubble_outline, size: 18),
                    SizedBox(width: 8),
                    Text('Discussion & Reactions'),
                  ]),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    const Icon(Icons.edit, size: 18),
                    const SizedBox(width: 8),
                    Text(l10n.edit),
                  ]),
                ),
                PopupMenuItem(
                  value: 'duplicate',
                  child: Row(children: [
                    const Icon(Icons.copy, size: 18),
                    const SizedBox(width: 8),
                    Text(l10n.duplicate),
                  ]),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(l10n.delete, style: const TextStyle(color: Colors.red)),
                  ]),
                ),
              ],
            ),
          ],
        ),
        onTap: onTap ?? () => TransactionConversationSheet.show(context, transaction: transaction),
      ),
    );
  }
}
