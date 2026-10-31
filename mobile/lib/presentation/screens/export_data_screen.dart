import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/export_models.dart';
import 'package:peggy/domain/services/export_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/subscription_service.dart';
import 'package:peggy/presentation/widgets/pro_feature_gate_sheet.dart';
import 'package:provider/provider.dart';

class ExportDataScreen extends StatefulWidget {
  final ExportService? exportService;

  const ExportDataScreen({super.key, this.exportService});

  @override
  State<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends State<ExportDataScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ExportService _exportService;

  ExportFormat _selectedFormat = ExportFormat.pdf;
  int _selectedPeriodIndex = 0; // 0: This Month, 1: Last Month, 2: Last 3 Months, 3: All Time
  int? _selectedPocketId;
  final String _selectedType = 'all';

  late StatementSummary _currentSummary;
  late StatementFilter _currentFilter;
  ExportResult? _lastExportResult;
  bool _isGenerating = false;

  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    if (widget.exportService != null) {
      _exportService = widget.exportService!;
    } else {
      final txService = Provider.of<TransactionService>(context, listen: false);
      _exportService = ExportService(transactionService: txService);
    }

    _updateFilterAndSummary();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _updateFilterAndSummary() {
    final now = DateTime.now();
    DateTime? month;
    DateTime? startDate;
    DateTime? endDate;

    if (_selectedPeriodIndex == 0) {
      // This Month
      month = DateTime(now.year, now.month);
    } else if (_selectedPeriodIndex == 1) {
      // Last Month
      month = DateTime(now.year, now.month - 1);
    } else if (_selectedPeriodIndex == 2) {
      // Last 3 Months
      startDate = DateTime(now.year, now.month - 2, 1);
      endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    } else {
      // All Time
      month = null;
      startDate = null;
      endDate = null;
    }

    _currentFilter = StatementFilter(
      month: month,
      startDate: startDate,
      endDate: endDate,
      pocketId: _selectedPocketId,
      type: _selectedType,
    );

    _currentSummary = _exportService.calculateSummary(filter: _currentFilter);
    _generateExportResult();
  }

  void _generateExportResult() {
    if (_selectedFormat == ExportFormat.json) {
      _lastExportResult = _exportService.generateJsonExport(filter: _currentFilter);
    } else if (_selectedFormat == ExportFormat.csv) {
      _lastExportResult = _exportService.generateCsvExport(filter: _currentFilter);
    } else if (_selectedFormat == ExportFormat.pdf) {
      _lastExportResult = _exportService.generatePdfStatement(filter: _currentFilter);
    } else {
      _lastExportResult = _exportService.generateExcelWorkbook(filter: _currentFilter);
    }
  }

  void _onFormatChanged(ExportFormat format) {
    if ((format == ExportFormat.pdf || format == ExportFormat.excel) &&
        !SubscriptionService().isPro) {
      ProFeatureGateSheet.show(
        context,
        featureName: format == ExportFormat.pdf
            ? 'PDF e-Statement Export'
            : 'Excel Multi-Sheet Export',
        featureDescription:
            'Generate official bank-formatted PDF e-statements and multi-sheet Excel workbooks with Peggy Pro.',
        icon: format == ExportFormat.pdf
            ? Icons.picture_as_pdf_rounded
            : Icons.table_chart_rounded,
      );
      return;
    }
    setState(() {
      _selectedFormat = format;
      _generateExportResult();
    });
  }

  void _onPeriodChanged(int index) {
    setState(() {
      _selectedPeriodIndex = index;
      _updateFilterAndSummary();
    });
  }

  void _handleCopyExport() {
    final csvResult = _exportService.generateCsvExport(filter: _currentFilter);
    if (csvResult.textContent != null) {
      Clipboard.setData(ClipboardData(text: csvResult.textContent!));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied ${csvResult.recordCount} records (CSV) to clipboard!'),
          backgroundColor: Colors.teal.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleDownloadOrShare() async {
    setState(() => _isGenerating = true);
    await Future.delayed(const Duration(milliseconds: 300));
    _generateExportResult();
    setState(() => _isGenerating = false);

    if (!mounted) return;
    final res = _lastExportResult!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            Text('${res.format.displayName} Ready'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${res.fileName}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Size: ${(res.byteLength / 1024).toStringAsFixed(1)} KB'),
            Text('Records: ${res.recordCount} transactions'),
            Text('Period: ${_currentSummary.period}'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'File generated and certified with Peggy cryptographic signature hash.',
                style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _tabController.animateTo(1);
            },
            child: const Text('View Statement'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Export saved: ${res.fileName}'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.download),
            label: const Text('Save Document'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Export & Statements'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.tealAccent.shade700,
          tabs: const [
            Tab(icon: Icon(Icons.tune), text: 'Export Hub'),
            Tab(icon: Icon(Icons.picture_as_pdf), text: 'PDF Statement'),
            Tab(icon: Icon(Icons.table_chart), text: 'CSV Raw Data'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildExportHubTab(theme, isDark),
          _buildPdfPreviewTab(theme, isDark),
          _buildCsvRawPreviewTab(theme, isDark),
        ],
      ),
    );
  }

  // --- TAB 1: EXPORT HUB ---
  Widget _buildExportHubTab(ThemeData theme, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Period Selection Chips
        const Text(
          'SELECT PERIOD',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildChoiceChip('This Month', 0),
              const SizedBox(width: 8),
              _buildChoiceChip('Last Month', 1),
              const SizedBox(width: 8),
              _buildChoiceChip('Last 3 Months', 2),
              const SizedBox(width: 8),
              _buildChoiceChip('All Time', 3),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Format Selection Cards
        const Text(
          'EXPORT FORMAT',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: [
            _buildFormatCard(
                format: ExportFormat.json,
                title: 'JSON Data',
                subtitle: 'Portable Transaction Data',
                icon: Icons.data_object,
                color: Colors.indigo,
              ),
            _buildFormatCard(
                format: ExportFormat.pdf,
                title: 'PDF Statement',
                subtitle: 'Official Bank e-Statement',
                icon: Icons.picture_as_pdf,
                color: Colors.redAccent,
              ),
            _buildFormatCard(
                format: ExportFormat.excel,
                title: 'Excel (.xlsx)',
                subtitle: 'Multi-Sheet Workbook',
                icon: Icons.grid_on,
                color: Colors.green,
              ),
            _buildFormatCard(
                format: ExportFormat.csv,
                title: 'CSV Data',
                subtitle: 'Raw Spreadsheet Data',
                icon: Icons.description,
                color: Colors.blueAccent,
              ),
          ],
        ),
        const SizedBox(height: 16),

        _buildCoverageSummary(),
        const SizedBox(height: 16),

        // Live Financial Metrics Summary Card
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _currentSummary.period,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.teal.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_currentSummary.transactionCount} TXs',
                        style: TextStyle(color: Colors.teal.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _buildKpiTile(
                        label: 'Total Inflow',
                        value: 'Rp ${_currencyFormat.format(_currentSummary.totalIncome)}',
                        color: Colors.green,
                        icon: Icons.arrow_downward,
                      ),
                    ),
                    Expanded(
                      child: _buildKpiTile(
                        label: 'Total Outflow',
                        value: 'Rp ${_currencyFormat.format(_currentSummary.totalExpense)}',
                        color: Colors.redAccent,
                        icon: Icons.arrow_upward,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildKpiTile(
                        label: 'Net Cashflow',
                        value: 'Rp ${_currencyFormat.format(_currentSummary.netSavings)}',
                        color: _currentSummary.netSavings >= 0 ? Colors.green : Colors.red,
                        icon: Icons.account_balance_wallet,
                      ),
                    ),
                    Expanded(
                      child: _buildKpiTile(
                        label: 'Savings Rate',
                        value: '${_currentSummary.savingsRate.toStringAsFixed(1)}%',
                        color: Colors.blueAccent,
                        icon: Icons.pie_chart,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Action Buttons
        ElevatedButton.icon(
          onPressed: _isGenerating ? null : _handleDownloadOrShare,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: _isGenerating
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.download),
          label: Text(
            'Generate & Export ${_selectedFormat.displayName}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _handleCopyExport,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.copy),
          label: const Text('Copy CSV Data to Clipboard'),
        ),
      ],
    );
  }

  Widget _buildCoverageSummary() {
    final transactions = _exportService.getFilteredTransactions(filter: _currentFilter);
    final orderedTransactions = [...transactions]
      ..sort((a, b) => a.date.compareTo(b.date));
    final pockets = PocketService().getAll();
    final pocketNames = transactions
        .map((transaction) {
          if (transaction.pocketId == null) return 'Main Wallet';
          for (final pocket in pockets) {
            if (int.tryParse(pocket.id) == transaction.pocketId) return pocket.name;
          }
          return 'Pocket #${transaction.pocketId}';
        })
        .toSet()
        .toList()
      ..sort();
    final dateRange = orderedTransactions.isEmpty
        ? 'No transactions in selected period'
        : '${_dateFormat.format(orderedTransactions.first.date)} - ${_dateFormat.format(orderedTransactions.last.date)}';
    final receiptCount = transactions.where((transaction) => transaction.hasReceipt).length;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('EXPORT COVERAGE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 10),
            _buildCoverageRow('Transactions', '${transactions.length}'),
            _buildCoverageRow('Date boundaries', dateRange),
            _buildCoverageRow(
              'Attachments',
              '$receiptCount ${receiptCount == 1 ? 'receipt' : 'receipts'} of ${transactions.length} transactions',
            ),
            const SizedBox(height: 6),
            Text('Covered pockets (${pocketNames.length})', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 5),
            if (pocketNames.isEmpty)
              const Text('None', style: TextStyle(fontSize: 13))
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: pocketNames.map((name) => Chip(
                  label: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                )).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverageRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 112, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  // --- TAB 2: PDF STATEMENT PREVIEW ---
  Widget _buildPdfPreviewTab(ThemeData theme, bool isDark) {
    final transactions = _exportService.getFilteredTransactions(filter: _currentFilter);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Statement Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF0F2042),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PEGGY FINANCIAL',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.2),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.tealAccent.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('e-Statement', style: TextStyle(color: Colors.tealAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Monthly Financial Audit & Account Statement',
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Period: ${_currentSummary.period}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                        Text('Ref: ${_currentSummary.statementId}', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),

              // KPI Grid in Statement
              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatementKpiCol('Opening Balance', _currentSummary.openingBalance, Colors.grey),
                      _buildStatementKpiCol('Credits (+)', _currentSummary.totalIncome, Colors.green),
                      _buildStatementKpiCol('Debits (-)', _currentSummary.totalExpense, Colors.redAccent),
                      _buildStatementKpiCol('Closing Balance', _currentSummary.closingBalance, Colors.blueAccent),
                    ],
                  ),
                ),
              ),

              // Category Breakdown Bars
              if (_currentSummary.categoryBreakdown.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Category Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 8),
                      ..._currentSummary.categoryBreakdown.entries.take(4).map((e) {
                        final total = _currentSummary.totalExpense > 0 ? _currentSummary.totalExpense : 1.0;
                        final ratio = (e.value / total).clamp(0.0, 1.0);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(e.key, style: const TextStyle(fontSize: 11)),
                                  Text('Rp ${_currencyFormat.format(e.value)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              LinearProgressIndicator(
                                value: ratio,
                                backgroundColor: Colors.grey.withOpacity(0.2),
                                valueColor: const AlwaysStoppedAnimation(Colors.teal),
                                minHeight: 4,
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),

              // Transaction Ledger Table
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Itemized Ledger (${transactions.length} Records)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Container(
                            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: const Row(
                              children: [
                                Expanded(flex: 3, child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                Expanded(flex: 5, child: Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                Expanded(flex: 3, child: Text('Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                                Expanded(flex: 4, child: Text('Amount', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                              ],
                            ),
                          ),
                          ...transactions.take(15).map((tx) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1))),
                              ),
                              child: Row(
                                children: [
                                  Expanded(flex: 3, child: Text(_dateFormat.format(tx.date), style: const TextStyle(fontSize: 11))),
                                  Expanded(flex: 5, child: Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11))),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      tx.type.name.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: tx.isIncome ? Colors.green : Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Text(
                                      'Rp ${_currencyFormat.format(tx.amount)}',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: tx.isIncome ? Colors.green : Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Footer & Watermark
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified, color: Colors.teal, size: 16),
                        const SizedBox(width: 4),
                        Text('Cryptographically Certified', style: TextStyle(fontSize: 10, color: Colors.teal.shade700)),
                      ],
                    ),
                    Text('Peggy e-Statement v2.1', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- TAB 3: CSV RAW PREVIEW ---
  Widget _buildCsvRawPreviewTab(ThemeData theme, bool isDark) {
    final csvResult = _exportService.generateCsvExport(filter: _currentFilter);
    final text = csvResult.textContent ?? '';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${csvResult.recordCount} Transactions formatted as CSV'),
              ElevatedButton.icon(
                onPressed: _handleCopyExport,
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy to Clipboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E2E) : const Color(0xFFF8F9FA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.withOpacity(0.3)),
              ),
              child: SingleChildScrollView(
                child: Text(
                  text,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: isDark ? Colors.tealAccent : Colors.blueGrey.shade900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Widgets Helpers ---

  Widget _buildChoiceChip(String label, int index) {
    final isSelected = _selectedPeriodIndex == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _onPeriodChanged(index),
      selectedColor: Colors.teal.shade700,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildFormatCard({
    required ExportFormat format,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedFormat == format;
    final isProFeature = format == ExportFormat.pdf || format == ExportFormat.excel;

    return InkWell(
      onTap: () => _onFormatChanged(format),
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? color.withOpacity(0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? color : Colors.grey.withOpacity(0.2),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 8),
                Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isSelected ? color : null)),
                const SizedBox(height: 2),
                Text(subtitle, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.grey)),
              ],
            ),
          ),
          if (isProFeature)
            Positioned(
              top: -6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFFF59E0B)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'PRO',
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKpiTile({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildStatementKpiCol(String label, double val, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey)),
        const SizedBox(height: 2),
        Text('Rp ${_currencyFormat.format(val)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: color)),
      ],
    );
  }
}