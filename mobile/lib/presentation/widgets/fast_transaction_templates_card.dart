import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_template.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/transaction_template_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/widgets/manage_transaction_templates_sheet.dart';

/// Interactive dashboard card showcasing reusable fast transaction presets with 1-tap logging.
class FastTransactionTemplatesCard extends StatefulWidget {
  final List<Pocket> pockets;
  final VoidCallback? onTransactionLogged;
  final TransactionTemplateService? service;
  final String? currency;
  final Future<Transaction> Function(TransactionTemplate template, int? pocketId)? onExecuteTemplate;

  const FastTransactionTemplatesCard({
    super.key,
    this.pockets = const [],
    this.onTransactionLogged,
    this.service,
    this.currency,
    this.onExecuteTemplate,
  });

  @override
  State<FastTransactionTemplatesCard> createState() =>
      _FastTransactionTemplatesCardState();
}

class _FastTransactionTemplatesCardState
    extends State<FastTransactionTemplatesCard> {
  late final TransactionTemplateService _templateService;
  bool _isLogging = false;

  @override
  void initState() {
    super.initState();
    _templateService = widget.service ?? TransactionTemplateService();
    if (!_templateService.isInitialized) {
      _templateService.initialize();
    }
  }

  String _formatAmount(double amount, String currency) {
    final isZeroDec = CurrencyAmountHelper.isZeroDecimal(currency);
    final formatter = NumberFormat(
      isZeroDec ? '#,###' : '#,##0.00',
      'id_ID',
    );
    final sym = CurrencyAmountHelper.getSymbol(currency);
    return '$sym ${formatter.format(amount)}';
  }

  String _resolveIconEmoji(String? icon, String category) {
    if (icon != null && icon.isNotEmpty) {
      if (icon == 'coffee') return '☕';
      if (icon == 'train') return '🚇';
      if (icon == 'sports') return '⚽';
      if (icon == 'restaurant') return '🍱';
      if (icon == 'local_gas_station') return '⛽';
      if (icon == 'shopping_cart') return '🛒';
      if (icon == 'movie') return '🎬';
      if (icon == 'receipt') return '💡';
      if (icon.length <= 4) return icon;
    }
    switch (category.toLowerCase()) {
      case 'food':
        return '🍔';
      case 'transport':
        return '🚗';
      case 'entertainment':
        return '🎮';
      case 'shopping':
        return '🛍️';
      case 'utilities':
        return '⚡';
      case 'health':
        return '💊';
      case 'salary':
      case 'income':
        return '💰';
      default:
        return '⚡';
    }
  }

  Future<void> _executeOneTapLog(
    TransactionTemplate template,
    String currency,
  ) async {
    if (_isLogging) return;
    setState(() => _isLogging = true);
    HapticFeedback.mediumImpact();

    try {
      int? targetPocketId = template.pocketId;
      if (targetPocketId == null && widget.pockets.isNotEmpty) {
        targetPocketId = int.tryParse(widget.pockets.first.id);
      }

      final tx = widget.onExecuteTemplate != null
          ? await widget.onExecuteTemplate!(template, targetPocketId)
          : await _templateService.executeTemplate(
              template,
              pocketId: targetPocketId,
            );

      if (mounted) {
        final formatted = _formatAmount(template.amount, currency);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF0F172A),
            duration: const Duration(seconds: 4),
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Logged "${template.title}" ($formatted)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: 'Undo',
              textColor: Colors.amberAccent,
              onPressed: () async {
                HapticFeedback.lightImpact();
                if (widget.onExecuteTemplate == null) {
                  await TransactionService().deleteTransaction(
                    tx.id,
                    reason: 'User tapped Undo on Fast Preset',
                  );
                }
                widget.onTransactionLogged?.call();
              },
            ),
          ),
        );
      }

      widget.onTransactionLogged?.call();
    } catch (e, stack) {
      debugPrint('[FastTransactionTemplatesCard] Error logging preset: $e\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to log preset: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLogging = false);
      }
    }
  }

  void _openInAddForm(TransactionTemplate template) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          initialTitle: template.title,
          initialAmount: template.amount,
          initialType: template.type,
          initialPocketId: template.pocketId,
        ),
      ),
    ).then((_) => widget.onTransactionLogged?.call());
  }

  void _showPresetOptionsSheet(
    TransactionTemplate template,
    String currency,
  ) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Text(
                  _resolveIconEmoji(template.icon, template.category),
                  style: const TextStyle(fontSize: 24),
                ),
                title: Text(
                  template.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${_formatAmount(template.amount, currency)} • ${template.category.toUpperCase()}',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.flash_on, color: Colors.amber),
                title: const Text('1-Tap Log Now'),
                onTap: () {
                  Navigator.pop(ctx);
                  _executeOneTapLog(template, currency);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note, color: Colors.blue),
                title: const Text('Open & Edit in Add Form'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openInAddForm(template);
                },
              ),
              ListTile(
                leading: Icon(
                  template.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: Colors.amber,
                ),
                title: Text(template.isPinned ? 'Unpin Preset' : 'Pin to Front'),
                onTap: () {
                  Navigator.pop(ctx);
                  _templateService.togglePin(template.id);
                },
              ),
              ListTile(
                leading: const Icon(Icons.tune, color: Colors.teal),
                title: const Text('Manage All Presets'),
                onTap: () {
                  Navigator.pop(ctx);
                  ManageTransactionTemplatesSheet.show(
                    context,
                    service: _templateService,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Delete Preset', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  _templateService.deleteTemplate(template.id);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currency = widget.currency ??
        () {
          try {
            return Provider.of<ThemeProvider>(context, listen: false).currency;
          } catch (_) {
            return 'IDR';
          }
        }();

    return AnimatedBuilder(
      animation: _templateService,
      builder: (context, _) {
        final templates = _templateService.activeTemplates;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: Colors.amber,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fast Presets',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '1-tap launch repeated transactions',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('Manage', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      ManageTransactionTemplatesSheet.show(
                        context,
                        service: _templateService,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Horizontal Presets Carousel
              SizedBox(
                height: 106,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: templates.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    // Last item is "+ Add Preset" button
                    if (index == templates.length) {
                      return InkWell(
                        onTap: () {
                          ManageTransactionTemplatesSheet.show(
                            context,
                            service: _templateService,
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 84,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                              style: BorderStyle.solid,
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            color: isDark
                                ? Colors.grey[900]!.withValues(alpha: 0.4)
                                : Colors.grey[50],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_circle_outline,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                size: 24,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Add Preset',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final template = templates[index];
                    final emoji = _resolveIconEmoji(
                      template.icon,
                      template.category,
                    );
                    final formattedNominal =
                        _formatAmount(template.amount, currency);

                    return Material(
                      color: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1,
                      shadowColor: Colors.black.withValues(alpha: 0.1),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _executeOneTapLog(template, currency),
                        onLongPress: () =>
                            _showPresetOptionsSheet(template, currency),
                        child: Container(
                          width: 140,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: template.isPinned
                                  ? Colors.amber.withValues(alpha: 0.5)
                                  : (isDark
                                      ? Colors.grey[800]!
                                      : Colors.grey[200]!),
                              width: template.isPinned ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Top row: emoji + pinned icon + 1-tap chip
                              Row(
                                children: [
                                  Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const Spacer(),
                                  if (template.isPinned)
                                    const Icon(
                                      Icons.push_pin,
                                      size: 13,
                                      color: Colors.amber,
                                    ),
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      '⚡ 1-Tap',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Middle: Title
                              Text(
                                template.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),

                              // Bottom: Nominal Amount
                              Text(
                                formattedNominal,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: template.isIncome
                                      ? AppColors.incomeGreen
                                      : (isDark
                                          ? Colors.amber.shade300
                                          : Colors.amber.shade900),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
