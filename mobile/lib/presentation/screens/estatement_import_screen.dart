import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/statement_row.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/app_lock_service.dart';
import 'package:peggy/domain/services/category_service.dart';
import 'package:peggy/domain/services/estatement_matcher_service.dart';
import 'package:peggy/domain/services/estatement_parser_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/screens/balance_reconciliation_screen.dart';

enum StatementFilter { all, newOnly, duplicatesOnly }

class EStatementImportScreen extends StatefulWidget {
  final Pocket? initialPocket;

  const EStatementImportScreen({super.key, this.initialPocket});

  @override
  State<EStatementImportScreen> createState() => _EStatementImportScreenState();
}

class _EStatementImportScreenState extends State<EStatementImportScreen> with SingleTickerProviderStateMixin {
  final PocketService _pocketService = PocketService();
  final CategoryService _categoryService = CategoryService();
  final EStatementParserService _parserService = EStatementParserService();
  final EStatementMatcherService _matcherService = EStatementMatcherService();

  late TabController _tabController;
  final TextEditingController _pasteController = TextEditingController();

  List<Pocket> _pockets = [];
  late Pocket _selectedPocket;
  List<Category> _allCategories = [];

  ParsedStatement? _parsedStatement;
  List<StatementRow> _processedRows = [];
  StatementFilter _currentFilter = StatementFilter.all;

  bool _isLoading = false;
  bool _isImporting = false;
  String? _pickedFileName;
  int? _pickedFileSize;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final pockets = _pocketService.getAll();
    final categories = CategoryManager.getCategories();

    Pocket initial = widget.initialPocket ??
        (pockets.isNotEmpty
            ? pockets.firstWhere(
                (p) => p.type == PocketType.bank || p.type == PocketType.ewallet,
                orElse: () => pockets.first,
              )
            : const Pocket(
                id: '1',
                name: 'Main Wallet',
                type: PocketType.cash,
                balance: 0,
              ));

    setState(() {
      _pockets = pockets;
      _selectedPocket = initial;
      _allCategories = categories;
      _isLoading = false;
    });
  }

  // ========================================================
  // FILE PICKING & PARSING
  // ========================================================

  Future<void> _pickStatementFile() async {
    try {
      AppLockService().pauseLockForTemporaryAction();
      FilePickerResult? result;
      try {
        result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['csv', 'txt', 'tsv'],
          withData: true,
        );
      } finally {
        AppLockService().resumeLockAfterTemporaryAction();
      }

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      String content = '';

      if (file.bytes != null) {
        content = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString();
      }

      if (content.trim().isEmpty) {
        _showErrorSnackBar('Selected file is empty.');
        return;
      }

      setState(() {
        _pickedFileName = file.name;
        _pickedFileSize = file.size;
      });

      _processContent(content);
    } catch (e) {
      _showErrorSnackBar('Failed to read file: $e');
    }
  }

  void _processContent(String content, {String? bankHint}) {
    setState(() => _isLoading = true);

    try {
      final parsed = _parserService.parse(content, bankHint: bankHint);

      if (parsed.rows.isEmpty) {
        _showErrorSnackBar('No valid transaction rows found in the statement.');
        setState(() {
          _isLoading = false;
          _parsedStatement = null;
          _processedRows = [];
        });
        return;
      }

      // Run deduplication matcher against selected pocket
      final matchedRows = _matcherService.matchAndDeduplicate(
        pocket: _selectedPocket,
        rows: parsed.rows,
      );

      setState(() {
        _parsedStatement = parsed;
        _processedRows = matchedRows;
        _isLoading = false;
      });
    } catch (e) {
      _showErrorSnackBar('Error parsing statement: $e');
      setState(() => _isLoading = false);
    }
  }

  void _loadSample(String name, String sampleContent, String bankName) {
    setState(() {
      _pickedFileName = '$name (Demo Sample)';
      _pickedFileSize = sampleContent.length;
    });
    _processContent(sampleContent, bankHint: bankName);
  }

  // ========================================================
  // ROW INTERACTIONS & CATEGORY SELECTION
  // ========================================================

  void _toggleRowSelection(int index) {
    setState(() {
      _processedRows[index].isSelected = !_processedRows[index].isSelected;
    });
  }

  void _selectAll(bool select) {
    setState(() {
      for (final row in _processedRows) {
        if (_currentFilter == StatementFilter.newOnly && row.isDuplicate) continue;
        if (_currentFilter == StatementFilter.duplicatesOnly && !row.isDuplicate) continue;
        row.isSelected = select;
      }
    });
  }

  void _showCategoryPickerSheet(int rowIndex) {
    final row = _processedRows[rowIndex];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final filteredCats = row.type == TransactionType.income
            ? _allCategories.where((c) => c.type == 'income').toList()
            : _allCategories.where((c) => c.type == 'expense').toList();

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Change Category for "${row.description}"',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filteredCats.length,
                    itemBuilder: (context, i) {
                      final cat = filteredCats[i];
                      final isSelected = cat.id == row.categoryId;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: cat.color.withOpacity(0.15),
                          child: Icon(cat.icon, color: cat.color, size: 20),
                        ),
                        title: Text(cat.label ?? cat.id),
                        trailing: isSelected ? const Icon(Icons.check, color: AppColors.accent) : null,
                        onTap: () {
                          setState(() {
                            _processedRows[rowIndex].categoryId = cat.id;
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ========================================================
  // BATCH IMPORT EXECUTION
  // ========================================================

  Future<void> _executeImport() async {
    final selectedCount = _processedRows.where((r) => r.isSelected).length;
    if (selectedCount == 0) {
      _showErrorSnackBar('Please select at least one transaction to import.');
      return;
    }

    setState(() => _isImporting = true);

    try {
      final result = await _matcherService.importSelectedTransactions(
        pocket: _selectedPocket,
        rows: _processedRows,
        bankName: _parsedStatement?.bankName ?? 'Bank',
        statementEndingBalance: _parsedStatement?.endingBalance,
      );

      setState(() => _isImporting = false);

      if (!mounted) return;

      _showImportSuccessDialog(result);
    } catch (e) {
      setState(() => _isImporting = false);
      _showErrorSnackBar('Failed to import transactions: $e');
    }
  }

  void _showImportSuccessDialog(ImportResult result) {
    final l10nCurrency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 28),
              SizedBox(width: 10),
              Text('Import Successful!', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Successfully added ${result.importedCount} transactions to ${_selectedPocket.name}.',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  children: [
                    if (result.totalIncomeImported > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Income Added', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(
                            '+${l10nCurrency.format(result.totalIncomeImported)}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                          ),
                        ],
                      ),
                    if (result.totalExpenseImported > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Expense Added', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(
                            '-${l10nCurrency.format(result.totalExpenseImported)}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                          ),
                        ],
                      ),
                    ],
                    if (result.duplicateSkippedCount > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Duplicates Protected', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('${result.duplicateSkippedCount} skipped', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Updated Pocket Balance', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        Text(
                          l10nCurrency.format(result.finalPocketBalance),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBg),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx); // Close dialog
                Navigator.pop(context, true); // Return to previous screen
              },
              child: const Text('Done'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.darkBg,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BalanceReconciliationScreen(initialPocket: _selectedPocket),
                  ),
                );
              },
              child: const Text('Reconciliation View', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[800],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ========================================================
  // BUILD UI
  // ========================================================

  @override
  Widget build(BuildContext context) {
    final l10nCurrency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('E-Statement / Mutasi Importer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. Target Pocket Selector Header
                _buildPocketSelectorHeader(l10nCurrency),

                // 2. Either show Input Options (Tabs) OR Statement Review List
                Expanded(
                  child: _parsedStatement == null
                      ? _buildInputTabsSection()
                      : _buildStatementReviewSection(l10nCurrency),
                ),

                // 3. Bottom Sticky Action Bar (When rows are parsed)
                if (_parsedStatement != null) _buildBottomImportBar(l10nCurrency),
              ],
            ),
    );
  }

  Widget _buildPocketSelectorHeader(NumberFormat currencyFormat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.darkBg.withOpacity(0.08),
            child: Icon(
              _selectedPocket.type == PocketType.bank
                  ? Icons.account_balance
                  : (_selectedPocket.type == PocketType.ewallet ? Icons.account_balance_wallet : Icons.money),
              color: AppColors.darkBg,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Import Into Pocket', style: TextStyle(fontSize: 11, color: Colors.grey)),
                DropdownButtonHideUnderline(
                  child: DropdownButton<Pocket>(
                    value: _selectedPocket,
                    isDense: true,
                    isExpanded: true,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                    items: _pockets.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(
                          '${p.name} (${currencyFormat.format(p.balance)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (newPocket) {
                      if (newPocket != null) {
                        setState(() {
                          _selectedPocket = newPocket;
                          // Re-run matching against newly selected pocket if already parsed
                          if (_parsedStatement != null) {
                            _processedRows = _matcherService.matchAndDeduplicate(
                              pocket: _selectedPocket,
                              rows: _parsedStatement!.rows,
                            );
                          }
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputTabsSection() {
    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.darkBg,
            unselectedLabelColor: Colors.grey[600],
            indicatorColor: AppColors.accent,
            indicatorWeight: 3,
            tabs: const [
              Tab(icon: Icon(Icons.upload_file, size: 20), text: 'Upload File'),
              Tab(icon: Icon(Icons.paste, size: 20), text: 'Paste Text'),
              Tab(icon: Icon(Icons.science, size: 20), text: 'Demo Samples'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildFileUploadTab(),
              _buildPasteTextTab(),
              _buildDemoSamplesTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFileUploadTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: _pickStatementFile,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[300]!, style: BorderStyle.solid, width: 1.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.accent.withOpacity(0.12),
                    child: const Icon(Icons.cloud_upload_outlined, size: 36, color: AppColors.accent),
                  ),
                  const SizedBox(height: 16),
                  const Text('Choose Bank Statement File', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text(
                    'Supports CSV, TXT, or TSV exported from\nKlikBCA, myBCA, Livin\' Mandiri, BRImo, BNI, etc.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.darkBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    onPressed: _pickStatementFile,
                    icon: const Icon(Icons.folder_open, size: 18, color: Colors.white),
                    label: const Text('Browse Files', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildPrivacyNotice(),
        ],
      ),
    );
  }

  Widget _buildPasteTextTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Paste Mutasi / Statement Text',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Copy transaction history text from your mobile banking app or web statement and paste it below:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pasteController,
            maxLines: 8,
            decoration: InputDecoration(
              hintText: 'e.g.\n02/10 TRSF E-BANKING CR 500,000.00 CR\n05/10 QRIS KOPI KENANGAN 32,000.00 DB',
              hintStyle: TextStyle(fontSize: 12, color: Colors.grey[400]),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null && data!.text!.isNotEmpty) {
                      _pasteController.text = data.text!;
                    }
                  },
                  icon: const Icon(Icons.content_paste, size: 16),
                  label: const Text('Paste from Clipboard'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final text = _pasteController.text.trim();
                    if (text.isEmpty) {
                      _showErrorSnackBar('Please paste or enter some text first.');
                      return;
                    }
                    _processContent(text);
                  },
                  icon: const Icon(Icons.play_arrow, size: 18, color: Colors.white),
                  label: const Text('Parse Mutasi', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildPrivacyNotice(),
        ],
      ),
    );
  }

  Widget _buildDemoSamplesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Try Pre-configured Bank Statements', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text(
            'Test the parser, deduplication, and auto-reconciliation engine instantly with realistic Indonesian sample statements:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          _buildSampleCard(
            title: 'BCA Mutasi (KlikBCA Text)',
            subtitle: 'Includes QRIS, Transfer In, SPBU, Tokopedia, Biaya Adm',
            bank: 'BCA',
            color: const Color(0xFF005BAC),
            onTap: () => _loadSample('BCA KlikBCA', EStatementParserService.sampleBcaText, 'BCA'),
          ),
          const SizedBox(height: 12),
          _buildSampleCard(
            title: 'Bank Mandiri (Livin\' CSV)',
            subtitle: 'Includes Salary Inflow, Starbucks, PLN Utilities, Top-up',
            bank: 'Mandiri',
            color: const Color(0xFF003D79),
            onTap: () => _loadSample('Mandiri Livin', EStatementParserService.sampleMandiriCsv, 'Bank Mandiri'),
          ),
          const SizedBox(height: 12),
          _buildSampleCard(
            title: 'Bank BRI (BRImo CSV)',
            subtitle: 'Includes Family Transfer In, Alfamart, KAI Train, Apotek',
            bank: 'BRI',
            color: const Color(0xFF00529C),
            onTap: () => _loadSample('BRImo Statement', EStatementParserService.sampleBriCsv, 'BRI'),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleCard({
    required String title,
    required String subtitle,
    required String bank,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Text(bank.substring(0, bank.length > 3 ? 3 : bank.length).toUpperCase(),
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: onTap,
          child: const Text('Try', style: TextStyle(fontSize: 12)),
        ),
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Icon(Icons.shield_outlined, size: 18, color: Color(0xFF0284C7)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '100% Private & On-Device: Statements are parsed locally on your phone. No bank credentials, account numbers, or raw files are ever uploaded or transmitted.',
              style: TextStyle(fontSize: 11, color: Color(0xFF475569), height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // STATEMENT REVIEW & DEDUPLICATION VIEW
  // ========================================================

  Widget _buildStatementReviewSection(NumberFormat currencyFormat) {
    final ps = _parsedStatement!;
    final filtered = _getFilteredRows();

    final newCount = _processedRows.where((r) => !r.isDuplicate).length;
    final duplicateCount = _processedRows.where((r) => r.isDuplicate).length;
    final selectedCount = _processedRows.where((r) => r.isSelected).length;

    return Column(
      children: [
        // Statement Summary Header Card
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.darkBg.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(ps.bankName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        Text('${_processedRows.length} transactions', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        if (_pickedFileName != null) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '• $_pickedFileName' +
                                  (_pickedFileSize != null ? ' (${(_pickedFileSize! / 1024).toStringAsFixed(1)} KB)' : ''),
                              style: const TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                    icon: const Icon(Icons.close, size: 14),
                    label: const Text('Change File', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      setState(() {
                        _parsedStatement = null;
                        _processedRows = [];
                        _pickedFileName = null;
                      });
                    },
                  ),
                ],
              ),
              const Divider(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Inflow (CR)', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        Text(
                          '+${currencyFormat.format(ps.totalCredit)}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Outflow (DB)', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        Text(
                          '-${currencyFormat.format(ps.totalDebit)}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Filter Bar & Select All
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              ChoiceChip(
                label: Text('All (${_processedRows.length})'),
                selected: _currentFilter == StatementFilter.all,
                onSelected: (_) => setState(() => _currentFilter = StatementFilter.all),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text('New ($newCount)'),
                selected: _currentFilter == StatementFilter.newOnly,
                onSelected: (_) => setState(() => _currentFilter = StatementFilter.newOnly),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text('Duplicates ($duplicateCount)'),
                selected: _currentFilter == StatementFilter.duplicatesOnly,
                onSelected: (_) => setState(() => _currentFilter = StatementFilter.duplicatesOnly),
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => _selectAll(selectedCount < filtered.length),
                child: Text(selectedCount < filtered.length ? 'Select All' : 'Deselect All', style: const TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),

        // Transaction List View
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final row = filtered[index];
              final realIndex = _processedRows.indexOf(row);
              return _buildStatementRowItem(row, realIndex, currencyFormat);
            },
          ),
        ),
      ],
    );
  }

  List<StatementRow> _getFilteredRows() {
    switch (_currentFilter) {
      case StatementFilter.newOnly:
        return _processedRows.where((r) => !r.isDuplicate).toList();
      case StatementFilter.duplicatesOnly:
        return _processedRows.where((r) => r.isDuplicate).toList();
      case StatementFilter.all:
        return _processedRows;
    }
  }

  Widget _buildStatementRowItem(StatementRow row, int index, NumberFormat currencyFormat) {
    final isIncome = row.type == TransactionType.income;
    final dateFormatted = DateFormat('dd MMM yyyy').format(row.date);

    Category? matchedCat;
    try {
      matchedCat = _allCategories.firstWhere((c) => c.id == row.categoryId);
    } catch (_) {}

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: row.isDuplicate ? const Color(0xFFFDE68A) : (row.isSelected ? AppColors.darkBg.withOpacity(0.3) : Colors.grey[200]!),
          width: row.isSelected ? 1.2 : 1.0,
        ),
      ),
      color: row.isDuplicate ? const Color(0xFFFFFBEB) : Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _toggleRowSelection(index),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: row.isSelected,
                    activeColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    onChanged: (_) => _toggleRowSelection(index),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.description,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          dateFormatted + (row.referenceNo != null ? ' • Ref: ${row.referenceNo}' : ''),
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        (isIncome ? '+' : '-') + currencyFormat.format(row.amount),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => _showCategoryPickerSheet(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (matchedCat?.color ?? Colors.grey).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(matchedCat?.icon ?? Icons.category, size: 12, color: matchedCat?.color ?? Colors.grey[700]),
                              const SizedBox(width: 4),
                              Text(
                                matchedCat?.label ?? row.categoryId,
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: matchedCat?.color ?? Colors.grey[800]),
                              ),
                              const Icon(Icons.arrow_drop_down, size: 12, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (row.isDuplicate && row.duplicateReason != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.info_outline, size: 12, color: Color(0xFFD97706)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          row.duplicateReason!,
                          style: const TextStyle(fontSize: 10, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ========================================================
  // BOTTOM STICKY BAR
  // ========================================================

  Widget _buildBottomImportBar(NumberFormat currencyFormat) {
    final selectedCount = _processedRows.where((r) => r.isSelected).length;
    final simulatedBalance = _matcherService.calculateSimulatedBalance(
      pocket: _selectedPocket,
      rows: _processedRows,
    );

    final endingBalance = _parsedStatement?.endingBalance;
    final isEndingMatched = endingBalance != null && (simulatedBalance - endingBalance).abs() < 0.01;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Projected Pocket Balance', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(
                      currencyFormat.format(simulatedBalance),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.darkBg),
                    ),
                  ],
                ),
                if (isEndingMatched)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.check_circle, size: 12, color: Color(0xFF16A34A)),
                        SizedBox(width: 4),
                        Text('Matches Statement Balance', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF16A34A))),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkBg,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isImporting || selectedCount == 0 ? null : _executeImport,
                child: _isImporting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        'Import $selectedCount Selected Transactions',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
