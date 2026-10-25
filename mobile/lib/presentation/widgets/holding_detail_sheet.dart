import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';
import 'package:peggy/presentation/widgets/holding_transaction_form_sheet.dart';
import 'package:peggy/presentation/widgets/investment_sparkline.dart';

/// Modal bottom sheet displaying detailed position analytics, sparkline history,
/// and lot transaction logs for a specific holding.
class HoldingDetailSheet extends StatefulWidget {
  final InvestmentHolding holding;
  final AssetPriceQuote quote;
  final VoidCallback onHoldingChanged;

  const HoldingDetailSheet({
    super.key,
    required this.holding,
    required this.quote,
    required this.onHoldingChanged,
  });

  @override
  State<HoldingDetailSheet> createState() => _HoldingDetailSheetState();
}

class _HoldingDetailSheetState extends State<HoldingDetailSheet> {
  final InvestmentPortfolioService _service = InvestmentPortfolioService();
  List<InvestmentLotTransaction> _lots = [];
  bool _isLoadingLots = true;

  @override
  void initState() {
    super.initState();
    _loadLotHistory();
  }

  Future<void> _loadLotHistory() async {
    final lots = await _service.getTransactionsForHolding(widget.holding.id);
    if (mounted) {
      setState(() {
        _lots = lots;
        _isLoadingLots = false;
      });
    }
  }

  Future<void> _openAddLotSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HoldingTransactionFormSheet(existingHolding: widget.holding),
    );

    if (result == true) {
      widget.onHoldingChanged();
      _loadLotHistory();
    }
  }

  Future<void> _deleteHolding() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Delete Position?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to remove ${widget.holding.symbol} (${widget.holding.name}) from your portfolio? All lot transaction history will be purged.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      HapticFeedback.mediumImpact();
      await _service.deleteHolding(widget.holding.id);
      if (mounted) {
        Navigator.pop(context);
        widget.onHoldingChanged();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.holding;
    final q = widget.quote;
    final currencyFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: h.currency == 'IDR' ? 'Rp ' : r'$ ',
      decimalDigits: h.currency == 'IDR' ? 0 : 2,
    );

    final currentVal = h.currentValue(q.currentPrice);
    final pnl = h.unrealizedPnL(q.currentPrice);
    final pnlPct = h.unrealizedPnLPct(q.currentPrice);
    final isProfitable = pnl >= 0;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header Row: Symbol, Name & Badges
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: h.assetType.color.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: h.assetType.color.withOpacity(0.4)),
                      ),
                      child: Icon(h.assetType.icon, color: h.assetType.color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              h.symbol,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: h.assetType.color.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                h.assetType.shortLabel,
                                style: TextStyle(
                                  color: h.assetType.color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          h.name,
                          style: const TextStyle(fontSize: 13, color: Colors.white60),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                  tooltip: 'Delete Position',
                  onPressed: _deleteHolding,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Market Price & Sparkline Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Current Market Price', style: TextStyle(color: Colors.white60, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            currencyFmt.format(q.currentPrice),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                q.isPositiveChange ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                                color: q.isPositiveChange ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${q.isPositiveChange ? '+' : ''}${q.change24hPct.toStringAsFixed(2)}% (${currencyFmt.format(q.change24hAmount)})',
                                style: TextStyle(
                                  color: q.isPositiveChange ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      InvestmentSparkline(
                        data: q.sparkline,
                        isPositive: q.isPositiveChange,
                        height: 52,
                        width: 120,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: Colors.white12, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('24h Low: ${currencyFmt.format(q.low24h)}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                      Text('24h High: ${currencyFmt.format(q.high24h)}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Position Analytics Grid
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Position Summary', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          'Current Value',
                          currencyFmt.format(currentVal),
                          isBold: true,
                        ),
                      ),
                      Expanded(
                        child: _buildMetricTile(
                          'Total Capital Invested',
                          currencyFmt.format(h.totalInvested),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          'Unrealized Return',
                          '${isProfitable ? '+' : ''}${currencyFmt.format(pnl)} (${isProfitable ? '+' : ''}${pnlPct.toStringAsFixed(2)}%)',
                          textColor: isProfitable ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        ),
                      ),
                      Expanded(
                        child: _buildMetricTile(
                          'Quantity Held',
                          '${h.sharesQuantity} ${h.assetType == AssetType.stock ? 'Shares' : 'Units'}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          'Avg Buy Price (Cost Basis)',
                          currencyFmt.format(h.avgBuyPrice),
                        ),
                      ),
                      Expanded(
                        child: _buildMetricTile(
                          'Break-Even Price',
                          currencyFmt.format(h.avgBuyPrice),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Lot Transaction History Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Lot History & Orders',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Lot'),
                  onPressed: _openAddLotSheet,
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_isLoadingLots)
              const Center(child: CircularProgressIndicator())
            else if (_lots.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('No individual lots recorded yet.', style: TextStyle(color: Colors.white54)),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _lots.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final lot = _lots[i];
                  final isBuy = lot.type == LotTransactionType.buy;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: lot.type.color.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                isBuy ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                color: lot.type.color,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${lot.type.label} ${lot.quantity} @ ${currencyFmt.format(lot.pricePerUnit)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  DateFormat('dd MMM yyyy').format(lot.date),
                                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          currencyFmt.format(lot.totalNominal),
                          style: TextStyle(
                            color: lot.type.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, {Color? textColor, bool isBold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: textColor ?? Colors.white,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
