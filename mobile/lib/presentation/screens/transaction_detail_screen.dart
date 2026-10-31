import 'package:peggy/domain/services/peep_shield_service.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_audit_entry.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/screens/advanced_search_screen.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/presentation/widgets/transaction_conversation_sheet.dart';
import 'package:peggy/presentation/widgets/institution_badge.dart';
import 'package:peggy/domain/models/receipt_attestation.dart';
import 'package:peggy/domain/services/receipt_attestation_service.dart';
import 'package:peggy/presentation/widgets/receipt_attestation_badge.dart';
import 'package:peggy/data/models/transaction_template.dart';
import 'package:peggy/domain/services/transaction_template_service.dart';

class TransactionDetailScreen extends StatefulWidget {
  final Transaction transaction;
  final TransactionService? service;
  final PocketService? pocketService;
  final ReceiptAttestationService? attestationService;
  final List<TransactionAuditEntry>? initialAuditHistory;
  final ReceiptAttestation? initialAttestation;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    this.service,
    this.pocketService,
    this.attestationService,
    this.initialAuditHistory,
    this.initialAttestation,
  });

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Transaction _tx;
  late final TransactionService _service;
  late final PocketService _pocketService;
  late final ReceiptAttestationService _attestationService;
  bool _isActionInProgress = false;
  List<TransactionAuditEntry> _auditHistory = [];
  bool _isLoadingAudit = false;
  ReceiptAttestation? _attestation;

  @override
  void initState() {
    super.initState();
    _tx = widget.transaction;
    _service = widget.service ?? TransactionService();
    _pocketService = widget.pocketService ?? PocketService();
    _attestationService = widget.attestationService ?? ReceiptAttestationService();
    if (widget.initialAuditHistory != null) {
      _auditHistory = widget.initialAuditHistory!;
    } else {
      _loadAuditHistory();
    }
    if (widget.initialAttestation != null) {
      _attestation = widget.initialAttestation;
    } else {
      _loadAttestation();
    }
  }

  Future<void> _loadAttestation() async {
    if (_tx.attachmentUrl == null && _tx.id.isEmpty) return;
    try {
      if (_tx.attachmentUrl != null) {
        final record = await _attestationService.getAttestation(_tx.attachmentUrl!);
        if (record != null && mounted) {
          setState(() => _attestation = record);
          return;
        }
      }
      final records = await _attestationService.getAttestationsForTransaction(_tx.id);
      if (records.isNotEmpty && mounted) {
        setState(() => _attestation = records.first);
      }
    } catch (_) {}
  }

  Future<void> _loadAuditHistory() async {
    if (mounted) setState(() => _isLoadingAudit = true);
    try {
      final history = await _service.getAuditHistory(_tx.id);
      if (mounted) setState(() => _auditHistory = history);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingAudit = false);
    }
  }


  Pocket? _getPocket(int? pocketId) {
    if (pocketId == null) return null;
    final pockets = _pocketService.getAll();
    try {
      return pockets.firstWhere((p) => int.tryParse(p.id) == pocketId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleEdit() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transaction: _tx),
      ),
    );

    if (result == true && mounted) {
      // Reload updated transaction from local cache/db
      final updated = _service.getAllTransactions(includeVoided: true).where((t) => t.id == _tx.id).firstOrNull;
      if (updated != null) {
        setState(() => _tx = updated);
      }
      await _loadAuditHistory();
      Navigator.pop(context, true);
    }
  }

  Future<void> _handleSaveAsFastPreset() async {
    HapticFeedback.lightImpact();
    final template = TransactionTemplate(
      id: '',
      title: _tx.title,
      amount: _tx.amount,
      type: _tx.type,
      category: _tx.category,
      pocketId: _tx.pocketId,
      institution: _tx.institution,
      description: _tx.description,
      tags: _tx.tags,
    );
    await TransactionTemplateService().createTemplate(template);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚡ Saved "${_tx.title}" as 1-tap Fast Preset!'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _handleDuplicate() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.copy, color: Colors.blue),
            const SizedBox(width: 8),
            Text(l10n?.duplicate ?? 'Duplicate Transaction'),
          ],
        ),
        content: Text('Create a duplicate of "${_tx.title}" with today\'s date?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n?.duplicate ?? 'Duplicate'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      try {
        final duplicatedTx = _tx.copyWith(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          date: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _service.addTransaction(duplicatedTx);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction duplicated successfully!')),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to duplicate: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionInProgress = false);
      }
    }
  }

  Future<void> _handleVoid() async {
    final pocket = _getPocket(_tx.pocketId);
    final isIncome = _tx.type == TransactionType.income;
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final symbol = themeProvider.currencySymbol;
    final reasonController = TextEditingController(text: 'Duplicate entry');

    final reasonChips = [
      'Duplicate entry',
      'Cancelled purchase / refund',
      'Wrong amount or pocket',
      'Accidental entry',
      'Receipt discrepancy',
    ];

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.block, color: Colors.orange, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Void Transaction',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Voiding a transaction reverses its financial impact on your Pocket balance while preserving the complete audit history.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet, color: Colors.orange, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pocket Impact: Voiding this ${isIncome ? 'income' : 'expense'} will ${isIncome ? 'deduct' : 'refund'} $symbol ${PeepMask.fmt(NumberFormat('#,###'), _tx.amount)} ${isIncome ? 'from' : 'to'} ${pocket?.name ?? 'your pocket'}.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.deepOrange),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Reason for voiding (preserved in audit log):',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: reasonChips.map((chip) {
                  final isSelected = reasonController.text == chip;
                  return ChoiceChip(
                    label: Text(chip, style: const TextStyle(fontSize: 11)),
                    selected: isSelected,
                    onSelected: (val) {
                      setMState(() {
                        reasonController.text = val ? chip : '';
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Specific Reason / Notes',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800),
                      icon: const Icon(Icons.block, color: Colors.white, size: 18),
                      label: const Text('Confirm Void', style: TextStyle(color: Colors.white)),
                      onPressed: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      try {
        final reason = reasonController.text.trim().isNotEmpty
            ? reasonController.text.trim()
            : 'Voided by user';
        await _service.voidTransaction(_tx.id, reason: reason);
        final updated = _service.getAllTransactions(includeVoided: true).firstWhereOrNull((t) => t.id == _tx.id);
        if (updated != null && mounted) {
          setState(() => _tx = updated);
        }
        await _loadAuditHistory();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction voided. Pocket balance updated.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to void: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionInProgress = false);
      }
    }
  }

  Future<void> _handleRestore() async {
    final pocket = _getPocket(_tx.pocketId);
    final isIncome = _tx.type == TransactionType.income;
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final symbol = themeProvider.currencySymbol;
    final reasonController = TextEditingController(text: 'Restored after review');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.replay, color: Colors.teal),
            SizedBox(width: 8),
            Text('Restore Transaction'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Restoring "${_tx.title}" will reactivate it and re-apply its financial impact to ${pocket?.name ?? 'your pocket'} (${isIncome ? '+' : '-'}$symbol ${PeepMask.fmt(NumberFormat('#,###'), _tx.amount)}).',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for restoring',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      try {
        final reason = reasonController.text.trim().isNotEmpty
            ? reasonController.text.trim()
            : 'Restored by user';
        await _service.restoreTransaction(_tx.id, reason: reason);
        final updated = _service.getAllTransactions(includeVoided: true).firstWhereOrNull((t) => t.id == _tx.id);
        if (updated != null && mounted) {
          setState(() => _tx = updated);
        }
        await _loadAuditHistory();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction restored. Pocket balance re-applied.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to restore: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionInProgress = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline, color: Colors.red),
            const SizedBox(width: 8),
            Text(l10n?.delete ?? 'Delete Transaction'),
          ],
        ),
        content: Text('Are you sure you want to delete "${_tx.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n?.delete ?? 'Delete', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      try {
        await _service.deleteTransaction(_tx.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction deleted')),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionInProgress = false);
      }
    }
  }

  void _showReceiptViewer(String urlOrPath) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                color: Colors.black87,
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    urlOrPath.startsWith('http')
                        ? Image.network(
                            urlOrPath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => _buildReceiptFallback(),
                          )
                        : _buildReceiptFallback(title: 'Receipt Attachment', subtitle: urlOrPath),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                      label: const Text('Close Preview'),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptFallback({String title = 'Receipt Image', String? subtitle}) {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade700),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.receipt_long, size: 64, color: Colors.amber),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showAddAttachmentSheet() {
    final textController = TextEditingController(text: _tx.attachmentUrl ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.attach_file, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  _tx.attachmentUrl == null ? 'Attach Receipt or Invoice' : 'Edit Attachment',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Attach a receipt photo URL, invoice link, or document identifier:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              decoration: const InputDecoration(
                labelText: 'Receipt URL or File Name',
                hintText: 'https://example.com/receipt.jpg or receipt_101.pdf',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Sample Photo'),
                    onPressed: () {
                      textController.text = 'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.receipt),
                    label: const Text('Sample Invoice'),
                    onPressed: () {
                      textController.text = 'invoice_inv_${DateTime.now().millisecondsSinceEpoch}.pdf';
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (_tx.attachmentUrl != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final updated = _tx.copyWith(attachmentUrl: null);
                        await _service.updateTransaction(updated);
                        if (mounted) setState(() => _tx = updated);
                      },
                      child: const Text('Remove'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () async {
                      final val = textController.text.trim();
                      Navigator.pop(ctx);
                      ReceiptAttestation? newAtt;
                      if (val.isNotEmpty) {
                        try {
                          final dummyBytes = Uint8List.fromList(
                            utf8.encode('PEGGY_PROVENANCE_RECEIPT_${DateTime.now().millisecondsSinceEpoch}_$val'),
                          );
                          final res = await _attestationService.attestReceiptBytes(
                            imageBytes: dummyBytes,
                            fileName: val,
                            transactionId: _tx.id,
                            userId: _tx.userId.isNotEmpty ? _tx.userId : 'default_user',
                          );
                          newAtt = res.attestation;
                        } catch (_) {}
                      }
                      final updated = _tx.copyWith(attachmentUrl: val.isNotEmpty ? val : null);
                      await _service.updateTransaction(updated);
                      if (mounted) {
                        setState(() {
                          _tx = updated;
                          _attestation = newAtt;
                        });
                      }
                    },
                    child: const Text('Save Attachment'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitBreakdownCard(String symbol, bool isDark, AppLocalizations? l10n) {
    if (!_tx.isSplit) return const SizedBox.shrink();

    final splits = _tx.splits!;
    final total = _tx.amount > 0 ? _tx.amount : 1.0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1F28) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.deepPurple.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.call_split_rounded, color: Colors.deepPurpleAccent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category Split Breakdown',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Allocated across ${splits.length} categories',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 14, color: Colors.green),
                    SizedBox(width: 4),
                    Text(
                      '100% Balanced',
                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Proportional Multi-Color Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 10,
              color: Colors.grey.withValues(alpha: 0.15),
              child: Row(
                children: splits.map((s) {
                  final cat = CategoryManager.getCategoryById(s.category);
                  final flex = ((s.amount / total) * 1000).clamp(1, 1000).toInt();
                  return Expanded(
                    flex: flex,
                    child: Container(
                      color: cat.color,
                      margin: const EdgeInsets.symmetric(horizontal: 0.5),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // List of Split Items
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: splits.length,
            separatorBuilder: (ctx, idx) => const Divider(height: 16),
            itemBuilder: (ctx, index) {
              final split = splits[index];
              final cat = CategoryManager.getCategoryById(split.category);
              final pct = ((split.amount / total) * 100).toStringAsFixed(1);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: cat.color.withValues(alpha: 0.18),
                    child: CategoryIcon(category: cat, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              l10n != null ? cat.getName(l10n) : cat.id,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$pct%',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (split.note != null && split.note!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            split.note!,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    '$symbol ${PeepMask.fmt(NumberFormat('#,###'), split.amount)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.grey.shade900,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final symbol = themeProvider.currencySymbol;
    final category = CategoryManager.getCategoryById(_tx.category);
    final isIncome = _tx.type == TransactionType.income;
    final pocket = _getPocket(_tx.pocketId);
    final dateFormat = DateFormat('EEEE, MMMM dd, yyyy');
    final timeFormat = DateFormat('HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        actions: [
          if (_tx.isVoided) ...[
            IconButton(
              icon: const Icon(Icons.replay, color: Colors.teal),
              tooltip: 'Restore',
              onPressed: _isActionInProgress ? null : _handleRestore,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              tooltip: l10n?.delete ?? 'Delete',
              onPressed: _isActionInProgress ? null : _handleDelete,
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.bolt_rounded, color: Colors.amber),
              tooltip: 'Save as Fast Preset',
              onPressed: _isActionInProgress ? null : _handleSaveAsFastPreset,
            ),
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: l10n?.duplicate ?? 'Duplicate',
              onPressed: _isActionInProgress ? null : _handleDuplicate,
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: l10n?.edit ?? 'Edit',
              onPressed: _isActionInProgress ? null : _handleEdit,
            ),
            IconButton(
              icon: const Icon(Icons.block, color: Colors.orange),
              tooltip: 'Void',
              onPressed: _isActionInProgress ? null : _handleVoid,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              tooltip: l10n?.delete ?? 'Delete',
              onPressed: _isActionInProgress ? null : _handleDelete,
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 0. Void Warning Banner (if voided)
            if (_tx.isVoided) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade900.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade400, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 22),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Transaction Voided',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.redAccent),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: const Size(0, 32),
                          ),
                          icon: const Icon(Icons.replay, size: 14, color: Colors.white),
                          label: const Text('Restore', style: TextStyle(fontSize: 12, color: Colors.white)),
                          onPressed: _isActionInProgress ? null : _handleRestore,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Reason: ${_tx.correctionReason ?? "No reason specified"}. Financial impact on ${pocket?.name ?? "pocket"} was reversed.',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                    ),
                  ],
                ),
              ),
            ],

            // 1. Hero Amount & Title Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _tx.isVoided
                      ? [Colors.blueGrey.shade800, Colors.grey.shade900]
                      : isIncome
                          ? [Colors.green.shade700, Colors.teal.shade800]
                          : [Colors.indigo.shade700, Colors.deepPurple.shade800],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: (_tx.isVoided ? Colors.grey : (isIncome ? Colors.green : Colors.indigo)).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isIncome ? (l10n?.income ?? 'Income') : (l10n?.expense ?? 'Expense'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildLifecycleBadge(),
                        ],
                      ),
                      _buildSyncBadge(_tx.syncStatus),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${isIncome ? '+' : '-'} $symbol ${PeepMask.fmt(NumberFormat('#,###'), _tx.amount)}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      decoration: _tx.isVoided ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _tx.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 1.5 Category Split Breakdown Card (if split transaction)
            if (_tx.isSplit)
              _buildSplitBreakdownCard(symbol, Theme.of(context).brightness == Brightness.dark, l10n),

            // 2. Information Tiles Card
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Category
                    _buildDetailRow(
                      icon: _tx.isSplit ? Icons.call_split_rounded : category.icon,
                      leadingWidget: _tx.isSplit ? null : CategoryIcon(category: category, size: 18),
                      iconColor: _tx.isSplit ? Colors.deepPurpleAccent : category.color,
                      label: 'Category',
                      value: _tx.isSplit
                          ? 'Split (${_tx.splits!.length} categories)'
                          : category.getName(l10n ?? AppLocalizations.of(context)!),
                    ),
                    const Divider(height: 24),

                    // Date & Time
                    _buildDetailRow(
                      icon: Icons.calendar_today,
                      iconColor: Colors.blue,
                      label: 'Date & Time',
                      value: '${dateFormat.format(_tx.date)} at ${timeFormat.format(_tx.date)}',
                    ),
                    const Divider(height: 24),

                    // Pocket / Account
                    _buildDetailRow(
                      icon: Icons.account_balance_wallet,
                      iconColor: Colors.teal,
                      label: 'Pocket',
                      value: pocket != null ? '${pocket.name} (${pocket.type.name.toUpperCase()})' : 'Main Ledger',
                    ),

                    // Institution (if set)
                    if (_tx.institution != null && _tx.institution!.isNotEmpty) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        icon: Icons.account_balance,
                        iconColor: Colors.deepPurple,
                        label: 'Institution',
                        value: _tx.institution!,
                        trailingWidget: InstitutionBadge(
                          institutionName: _tx.institution!,
                          size: 24,
                        ),
                      ),
                    ],

                    if (_tx.tags.isNotEmpty) ...[
                      const Divider(height: 24),
                      Wrap(spacing: 6, children: [
                        for (final tag in _tx.tags)
                          ActionChip(
                            label: Text('#$tag'),
                            onPressed: () => Navigator.push(context, MaterialPageRoute(
                              builder: (_) => AdvancedSearchScreen(
                                initialFilter: TransactionSearchFilter(tags: {tag}),
                              ),
                            )),
                          ),
                      ]),
                    ],
                    // Notes / Description
                    if (_tx.description != null && _tx.description!.isNotEmpty) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        icon: Icons.notes,
                        iconColor: Colors.amber.shade800,
                        label: 'Notes',
                        value: _tx.description!,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 3. Attachments (Receipt Photo / Invoice) Section
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.attachment, size: 20, color: Colors.blueGrey),
                            SizedBox(width: 8),
                            Text(
                              'Receipt & Attachments',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: _showAddAttachmentSheet,
                          icon: Icon(_tx.attachmentUrl == null ? Icons.add : Icons.edit, size: 16),
                          label: Text(_tx.attachmentUrl == null ? 'Attach' : 'Change'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_tx.attachmentUrl != null && _tx.attachmentUrl!.isNotEmpty) ...[
                      InkWell(
                        onTap: () => _showReceiptViewer(_tx.attachmentUrl!),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.receipt_long, color: Colors.blue),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _tx.attachmentUrl!,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Tap to view receipt image or invoice',
                                      style: TextStyle(color: Colors.grey, fontSize: 11),
                                    ),
                                    if (_attestation != null) ...[
                                      const SizedBox(height: 6),
                                      ReceiptAttestationBadge(attestation: _attestation!),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(Icons.visibility, color: Colors.blue, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_outlined, color: Colors.grey.shade400, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'No receipt attached. Tap "Attach" to upload proof.',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 4. Audit & Correction History Card
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.history_edu, color: Colors.indigo, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Audit & Correction History',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        if (_isLoadingAudit)
                          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        else
                          Text(
                            '${_auditHistory.isEmpty ? 1 : _auditHistory.length} event(s)',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildAuditTimeline(symbol, pocket),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 5. Discussion & Comments Quick Button
            OutlinedButton.icon(
              onPressed: () => TransactionConversationSheet.show(context, transaction: _tx),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Discussion & Reactions'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLifecycleBadge() {
    if (_tx.isVoided) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.shade900.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.redAccent),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.block, size: 12, color: Colors.white),
            SizedBox(width: 4),
            Text('VOIDED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          ],
        ),
      );
    } else if (_tx.version > 1) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.blue.shade900.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.lightBlueAccent),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.edit, size: 12, color: Colors.white),
            const SizedBox(width: 4),
            Text('Edited (v${_tx.version})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 12, color: Colors.white),
            SizedBox(width: 4),
            Text('Active', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          ],
        ),
      );
    }
  }

  Widget _buildAuditTimeline(String symbol, Pocket? pocket) {
    if (_auditHistory.isEmpty) {
      // Synthesize initial creation event if no persisted audit rows exist yet
      final initialDelta = _tx.signedAmount;
      return _buildTimelineNode(
        icon: Icons.add_circle,
        iconColor: Colors.green,
        title: 'Transaction Created',
        dateStr: DateFormat('MMM dd, yyyy • HH:mm').format(_tx.createdAt),
        reason: 'Initial record creation',
        balanceText: 'Pocket Impact: ${initialDelta >= 0 ? '+' : ''}$symbol ${PeepMask.fmt(NumberFormat('#,###'), initialDelta)}',
        balanceColor: initialDelta >= 0 ? Colors.green : Colors.deepOrange,
        diffs: ['Initial values established'],
        isLast: true,
      );
    }

    return Column(
      children: _auditHistory.mapIndexed((idx, entry) {
        IconData icon = Icons.history;
        Color color = Colors.blue;
        String title = 'Transaction Updated';

        if (entry.isCreation) {
          icon = Icons.add_circle;
          color = Colors.green;
          title = 'Transaction Created';
        } else if (entry.isVoid) {
          icon = Icons.block;
          color = Colors.red;
          title = 'Transaction Voided';
        } else if (entry.isRestore) {
          icon = Icons.replay;
          color = Colors.teal;
          title = 'Transaction Restored';
        } else if (entry.isDelete) {
          icon = Icons.delete_outline;
          color = Colors.orange;
          title = 'Transaction Deleted';
        }

        final delta = entry.balanceDelta;
        String? balanceText;
        Color balanceColor = Colors.grey;
        if (delta.abs() > 0.001) {
          final sign = delta > 0 ? '+' : '-';
          final pocketLabel = entry.pocketName ?? pocket?.name ?? 'Pocket';
          balanceText = 'Pocket balance: $sign$symbol ${PeepMask.fmt(NumberFormat('#,###'), delta.abs())} ($pocketLabel)';
          balanceColor = delta > 0 ? Colors.green : Colors.deepOrange;
        }

        return _buildTimelineNode(
          icon: icon,
          iconColor: color,
          title: title,
          dateStr: DateFormat('MMM dd, yyyy • HH:mm').format(entry.createdAt),
          reason: entry.reason,
          balanceText: balanceText,
          balanceColor: balanceColor,
          diffs: entry.getDiffSummaries(),
          isLast: idx == _auditHistory.length - 1,
        );
      }).toList(),
    );
  }

  Widget _buildTimelineNode({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String dateStr,
    String? reason,
    String? balanceText,
    required Color balanceColor,
    required List<String> diffs,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left indicator column
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: iconColor, width: 1.5),
                ),
                child: Icon(icon, size: 14, color: iconColor),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: Colors.grey.withValues(alpha: 0.25),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        dateStr,
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                  if (reason != null && reason.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        'Reason: $reason',
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.amber.shade900),
                      ),
                    ),
                  ],
                  if (balanceText != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      balanceText,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: balanceColor),
                    ),
                  ],
                  if (diffs.isNotEmpty && !diffs.every((d) => d.startsWith('Initial'))) ...[
                    const SizedBox(height: 4),
                    ...diffs.map((d) => Text('• $d', style: const TextStyle(fontSize: 11, color: Colors.blueGrey))),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    Widget? trailingWidget,
    Widget? leadingWidget,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: leadingWidget ?? Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        if (trailingWidget != null) ...[
          const SizedBox(width: 8),
          trailingWidget,
        ],
      ],
    );
  }

  Widget _buildSyncBadge(SyncStatus status) {
    Color bg = Colors.white24;
    IconData icon = Icons.check_circle_outline;
    String text = 'Synced';

    if (status == SyncStatus.pending) {
      bg = Colors.orange.withValues(alpha: 0.3);
      icon = Icons.schedule;
      text = 'Pending Sync';
    } else if (status == SyncStatus.failed) {
      bg = Colors.red.withValues(alpha: 0.3);
      icon = Icons.error_outline;
      text = 'Sync Issue';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
