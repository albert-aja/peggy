import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/historical_balance.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/historical_balance_service.dart';
import 'package:peggy/presentation/screens/calendar_screen.dart';

class HistoricalBalanceScreen extends StatefulWidget {
  final Pocket? initialPocket;
  final List<Pocket>? allPockets;
  final bool autoFetch;

  const HistoricalBalanceScreen({
    super.key,
    this.initialPocket,
    this.allPockets,
    this.autoFetch = true,
  });

  @override
  State<HistoricalBalanceScreen> createState() => _HistoricalBalanceScreenState();
}

class _HistoricalBalanceScreenState extends State<HistoricalBalanceScreen> {
  final HistoricalBalanceService _service = HistoricalBalanceService();
  final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  Pocket? _selectedPocket;
  String _selectedRange = '30D'; // 30D, 3M, 6M, 1Y, YTD, Custom
  DateTime _fromDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _toDate = DateTime.now();
  String _interval = 'day';

  bool _isLoading = true;
  String? _errorMessage;
  HistoricalBalanceSeries? _seriesData;
  HistoricalBalancePoint? _selectedPoint;
  PocketOpeningBalanceModel? _openingBalance;

  @override
  void initState() {
    super.initState();
    _selectedPocket = widget.initialPocket;
    if (widget.autoFetch) {
      _loadHistoricalData();
    } else {
      _isLoading = false;
    }
  }

  void _onRangeSelected(String range) {
    final now = DateTime.now();
    DateTime from;
    String interval = 'day';

    switch (range) {
      case '30D':
        from = now.subtract(const Duration(days: 30));
        interval = 'day';
        break;
      case '3M':
        from = DateTime(now.year, now.month - 3, now.day);
        interval = 'day';
        break;
      case '6M':
        from = DateTime(now.year, now.month - 6, now.day);
        interval = 'month';
        break;
      case '1Y':
        from = DateTime(now.year - 1, now.month, now.day);
        interval = 'month';
        break;
      case 'YTD':
        from = DateTime(now.year, 1, 1);
        interval = 'day';
        break;
      case 'Custom':
        _showCustomDatePicker();
        return;
      default:
        from = now.subtract(const Duration(days: 30));
    }

    setState(() {
      _selectedRange = range;
      _fromDate = from;
      _toDate = now;
      _interval = interval;
    });
    _loadHistoricalData();
  }

  Future<void> _showCustomDatePicker() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
    );

    if (picked != null) {
      final days = picked.end.difference(picked.start).inDays;
      setState(() {
        _selectedRange = 'Custom';
        _fromDate = picked.start;
        _toDate = picked.end;
        _interval = days > 120 ? 'month' : 'day';
      });
      _loadHistoricalData();
    }
  }

  Future<void> _loadHistoricalData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final pId = _selectedPocket?.id;
      final series = await _service.fetchHistoricalSeries(
        pocketId: pId,
        from: _fromDate,
        to: _toDate,
        interval: _interval,
      );

      PocketOpeningBalanceModel? opening;
      if (pId != null && pId.isNotEmpty) {
        opening = await _service.fetchOpeningBalance(pocketId: pId);
      }

      setState(() {
        _seriesData = series;
        _openingBalance = opening;
        _selectedPoint = series.series.isNotEmpty ? series.series.last : null;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _showOpeningBalanceModal() {
    if (_selectedPocket == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a specific pocket to configure opening balance')),
      );
      return;
    }

    final amountController = TextEditingController(
      text: _openingBalance != null ? _openingBalance!.amount.toStringAsFixed(0) : '',
    );
    DateTime effectiveDate = _openingBalance != null ? _openingBalance!.effectiveDate : DateTime(DateTime.now().year, 1, 1);
    final notesController = TextEditingController(text: _openingBalance?.notes ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _openingBalance != null ? 'Edit Opening Balance' : 'Set Opening Balance',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Establishes an authoritative starting balance for ${_selectedPocket!.name}. Peggy will reconstruct balances from this date.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Opening Balance (${_selectedPocket!.currency})',
                      prefixText: '${_selectedPocket!.currency} ',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: effectiveDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setModalState(() {
                          effectiveDate = picked;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Effective Starting Date',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                      child: Text(DateFormat('yyyy-MM-dd').format(effectiveDate)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesController,
                    decoration: InputDecoration(
                      labelText: 'Notes (Optional)',
                      hintText: 'e.g. Initial bank balance on account setup',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkBg,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        final amt = double.tryParse(amountController.text.trim());
                        if (amt == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a valid numeric amount')),
                          );
                          return;
                        }

                        Navigator.pop(ctx);
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await _service.saveOpeningBalance(
                            pocketId: _selectedPocket!.id,
                            amount: amt,
                            currency: _selectedPocket!.currency,
                            effectiveDate: effectiveDate,
                            notes: notesController.text.trim(),
                          );
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Opening balance established successfully! Reconstructing history...')),
                          );
                          _loadHistoricalData();
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('Failed: $e')),
                          );
                        }
                      },
                      child: const Text('Save Starting Balance', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Historical Balances'),
        backgroundColor: AppColors.darkBg,
        foregroundColor: Colors.white,
        actions: [
          if (_selectedPocket != null)
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'Configure Starting Balance',
              onPressed: _showOpeningBalanceModal,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Ledger',
            onPressed: _loadHistoricalData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistoricalData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPocketSelector(),
              const SizedBox(height: 12),
              _buildRangeSelector(),
              const SizedBox(height: 16),
              if (_seriesData != null && _seriesData!.reconstructionPending)
                _buildReconstructionPendingBanner(),
              if (_isLoading)
                const SizedBox(height: 250, child: Center(child: CircularProgressIndicator()))
              else if (_errorMessage != null)
                _buildErrorCard()
              else if (_seriesData == null || _seriesData!.series.isEmpty)
                _buildEmptyState()
              else
                Column(
                  children: [
                    _buildBalanceCard(),
                    const SizedBox(height: 16),
                    _buildChartCard(),
                    const SizedBox(height: 16),
                    _buildPointDetailCard(),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPocketSelector() {
    final pockets = widget.allPockets ?? [];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Pocket?>(
          key: const ValueKey('pocket_selector_dropdown'),
          isExpanded: true,
          value: _selectedPocket,
          hint: const Text('Combined Cash Position (All Pockets)'),
          items: [
            const DropdownMenuItem<Pocket?>(
              value: null,
              child: Row(
                children: [
                  Icon(Icons.account_balance_wallet, color: AppColors.darkBg),
                  SizedBox(width: 8),
                  Text('All Pockets (Combined)', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ...pockets.map((p) => DropdownMenuItem<Pocket?>(
                  value: p,
                  child: Row(
                    children: [
                      Icon(
                        p.type == PocketType.bank
                            ? Icons.account_balance
                            : p.type == PocketType.ewallet
                                ? Icons.phone_android
                                : Icons.money,
                        size: 20,
                        color: AppColors.darkBg,
                      ),
                      const SizedBox(width: 8),
                      Text('${p.name} (${p.currency})'),
                    ],
                  ),
                )),
          ],
          onChanged: (val) {
            setState(() {
              _selectedPocket = val;
            });
            _loadHistoricalData();
          },
        ),
      ),
    );
  }

  Widget _buildRangeSelector() {
    final ranges = ['30D', '3M', '6M', '1Y', 'YTD', 'Custom'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ranges.map((r) {
          final isSelected = _selectedRange == r;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              key: ValueKey('range_$r'),
              label: Text(r),
              selected: isSelected,
              selectedColor: AppColors.darkBg,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              onSelected: (_) => _onRangeSelected(r),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReconstructionPendingBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber[300]!),
      ),
      child: Row(
        children: [
          const Icon(Icons.sync, color: Colors.amber, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reconstruction in progress',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.brown),
                ),
                Text(
                  'Historical snapshots are actively rebuilding. Calculations are live.',
                  style: TextStyle(fontSize: 12, color: Colors.brown[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
    final cur = _seriesData!.currency;
    final endBal = _seriesData!.endingBalance;
    final netChange = _seriesData!.netChange;
    final pctChange = _seriesData!.percentageChange;
    final isPositive = netChange >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkBg, Color(0xFF1A4A54)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _selectedPocket?.name ?? 'Combined Net Cash',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            _formatAmount(endBal, cur),
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                color: isPositive ? AppColors.incomeGreen : AppColors.expenseRed,
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                '${isPositive ? '+' : ''}${_formatAmount(netChange, cur)} (${pctChange.toStringAsFixed(1)}%)',
                style: TextStyle(
                  color: isPositive ? AppColors.incomeGreen : AppColors.expenseRed,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'over $_selectedRange',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard() {
    final points = _seriesData!.series;

    return Container(
      height: 240,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Balance Trajectory',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              if (_selectedPoint != null)
                Text(
                  DateFormat('dd MMM yyyy').format(_selectedPoint!.date),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GestureDetector(
              onTapDown: (details) => _handleChartTouch(details.localPosition, points),
              onHorizontalDragUpdate: (details) => _handleChartTouch(details.localPosition, points),
              child: CustomPaint(
                size: Size.infinite,
                painter: _HistoricalBalanceChartPainter(
                  points: points,
                  selectedPoint: _selectedPoint,
                  lineColor: AppColors.darkBg,
                  accentColor: AppColors.accent,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('dd MMM').format(_seriesData!.from),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
              Text(
                'Tap chart to inspect historical dates',
                style: TextStyle(fontSize: 10, color: Colors.grey[400]),
              ),
              Text(
                DateFormat('dd MMM').format(_seriesData!.to),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleChartTouch(Offset localPos, List<HistoricalBalancePoint> points) {
    if (points.isEmpty) return;
    final width = context.size?.width ?? 300;
    final double ratio = (localPos.dx / width).clamp(0.0, 1.0);
    final index = (ratio * (points.length - 1)).round().clamp(0, points.length - 1);
    setState(() {
      _selectedPoint = points[index];
    });
  }

  Widget _buildPointDetailCard() {
    if (_selectedPoint == null) return const SizedBox.shrink();

    final point = _selectedPoint!;
    final cur = point.currency;
    final isNetPositive = point.netChange >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'End of Day • ${DateFormat('EEEE, dd MMMM yyyy').format(point.date)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
              ),
              _buildCoverageBadge(point.coverageStatus),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Recorded Balance', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    _formatAmount(point.balance, cur),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.darkBg),
                  ),
                ],
              ),
              if (point.netChange != 0.0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Day Difference', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(
                      '${isNetPositive ? '+' : ''}${_formatAmount(point.netChange, cur)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isNetPositive ? AppColors.incomeGreen : AppColors.expenseRed,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.receipt_long, size: 18),
              label: Text('View Transactions on ${DateFormat('dd MMM').format(point.date)}'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.darkBg,
                side: const BorderSide(color: AppColors.darkBg),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CalendarScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverageBadge(HistoricalCoverageStatus status) {
    Color bg;
    Color fg;
    IconData icon;

    switch (status) {
      case HistoricalCoverageStatus.complete:
        bg = Colors.green[50]!;
        fg = Colors.green[800]!;
        icon = Icons.verified;
        break;
      case HistoricalCoverageStatus.reconstructedPartial:
        bg = Colors.blue[50]!;
        fg = Colors.blue[800]!;
        icon = Icons.auto_graph;
        break;
      case HistoricalCoverageStatus.unavailable:
        bg = Colors.grey[100]!;
        fg = Colors.grey[700]!;
        icon = Icons.info_outline;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(status.displayName, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 12),
          Text(
            _errorMessage ?? 'Failed to load historical data',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadHistoricalData,
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.history_toggle_off, size: 54, color: Colors.grey[400]),
          const SizedBox(height: 12),
          const Text(
            'No Historical Records Yet',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Establish an opening balance or log transactions to begin tracking historical balance progress.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (_selectedPocket != null)
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Set Opening Balance'),
              onPressed: _showOpeningBalanceModal,
            ),
        ],
      ),
    );
  }

  String _formatAmount(double amount, String currency) {
    if (currency == 'IDR') {
      return _currencyFormatter.format(amount);
    }
    return '$currency ${amount.toStringAsFixed(2)}';
  }
}

/// Custom painter rendering smooth historical balance curves with gradient fill and scrubber highlights.
class _HistoricalBalanceChartPainter extends CustomPainter {
  final List<HistoricalBalancePoint> points;
  final HistoricalBalancePoint? selectedPoint;
  final Color lineColor;
  final Color accentColor;

  _HistoricalBalanceChartPainter({
    required this.points,
    this.selectedPoint,
    required this.lineColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final double minBal = points.map((p) => p.balance).reduce((a, b) => a < b ? a : b);
    final double maxBal = points.map((p) => p.balance).reduce((a, b) => a > b ? a : b);
    final double range = (maxBal - minBal == 0) ? 1.0 : (maxBal - minBal);

    // Draw subtle grid lines
    final gridPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final path = Path();
    final fillPath = Path();

    final stepX = points.length > 1 ? size.width / (points.length - 1) : 0.0;

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final x = i * stepX;
      final normalizedY = (p.balance - minBal) / range;
      final y = size.height - (normalizedY * (size.height - 30) + 15);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    // Gradient fill under curve
    final gradient = LinearGradient(
      colors: [lineColor.withValues(alpha: 0.2), lineColor.withValues(alpha: 0.0)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
    final fillPaint = Paint()
      ..shader = gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Stroke line
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Highlight selected point
    if (selectedPoint != null) {
      final index = points.indexOf(selectedPoint!);
      if (index >= 0) {
        final x = index * stepX;
        final normalizedY = (selectedPoint!.balance - minBal) / range;
        final y = size.height - (normalizedY * (size.height - 30) + 15);

        // Vertical indicator line
        final scrubberPaint = Paint()
          ..color = accentColor.withValues(alpha: 0.5)
          ..strokeWidth = 1.5;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), scrubberPaint);

        // Outer glow
        final glowPaint = Paint()..color = accentColor.withValues(alpha: 0.3);
        canvas.drawCircle(Offset(x, y), 8, glowPaint);

        // Core dot
        final dotPaint = Paint()..color = accentColor;
        canvas.drawCircle(Offset(x, y), 4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HistoricalBalanceChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.selectedPoint != selectedPoint;
  }
}
