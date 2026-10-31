import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:peggy/presentation/screens/education_path_screen.dart';
import 'package:peggy/presentation/screens/achievements_screen.dart';
import 'package:peggy/core/services/offline_sync_service.dart';
import 'package:peggy/presentation/widgets/sync_conflict_preview_modal.dart';
import 'package:peggy/domain/services/qris_parser.dart';
import 'package:peggy/domain/services/bank_launcher_service.dart';
import 'package:peggy/presentation/screens/qris_scanner_screen.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';
import 'package:peggy/presentation/screens/aquascape_screen.dart';
import 'package:flutter/material.dart';
import 'package:peggy/presentation/screens/bill_manager_screen.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/widgets/transaction_card.dart';
import 'package:peggy/presentation/widgets/bottom_navbar.dart';
import 'package:peggy/presentation/screens/pocket_screen.dart';
import 'package:peggy/presentation/screens/calendar_screen.dart';
import 'package:peggy/presentation/screens/insights_screen.dart';
import 'package:peggy/presentation/screens/contacts_screen.dart';
import 'package:peggy/presentation/screens/settings_screen.dart';
import 'package:peggy/presentation/screens/recurring_screen.dart';
import 'package:peggy/presentation/screens/currency_exchange_screen.dart';
import 'package:peggy/presentation/screens/daily_item_price_screen.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';
import 'package:peggy/presentation/widgets/economic_pulse_card.dart';
import 'package:peggy/presentation/widgets/daily_price_ticker_card.dart';
import 'package:peggy/presentation/screens/what_if_simulation_screen.dart';
import 'package:peggy/presentation/screens/credit_score_screen.dart';
import 'package:peggy/presentation/screens/shared_wallet_hub_screen.dart';
import 'package:peggy/presentation/screens/ai_chat_screen.dart';
import 'package:peggy/presentation/widgets/notification_bell_button.dart';
import 'package:peggy/presentation/widgets/skeleton_loader.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/category.dart';
import 'add_transaction_screen.dart';
import 'package:peggy/presentation/screens/bill_splitter_screen.dart';
import 'package:peggy/presentation/screens/transaction_detail_screen.dart';
import 'package:peggy/domain/services/step_up_auth_service.dart';
import 'package:peggy/presentation/screens/balance_reconciliation_screen.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/presentation/widgets/tag_filter_bar.dart';
import 'package:peggy/presentation/widgets/pocket_type_filter_bar.dart';
import 'package:peggy/presentation/screens/advanced_search_screen.dart';
import 'package:peggy/data/models/dashboard_widget_item.dart';
import 'package:peggy/domain/services/dashboard_customization_service.dart';
import 'package:peggy/presentation/widgets/realtime_toast_overlay.dart';
import 'package:peggy/presentation/screens/customize_dashboard_screen.dart';
import 'package:peggy/domain/models/money_availability_summary.dart';
import 'package:peggy/domain/services/money_availability_service.dart';
import 'package:peggy/presentation/widgets/money_availability_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/core/services/cold_start_service.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/presentation/widgets/amount_range_filter_sheet.dart';
import 'package:peggy/core/services/background_connectivity_listener.dart';
import 'package:peggy/presentation/widgets/connectivity_status_banner.dart';
import 'package:peggy/presentation/screens/investment_portfolio_screen.dart';
import 'package:peggy/presentation/widgets/portfolio_dashboard_card.dart';
import 'package:peggy/core/feature_registry/feature_registry.dart';
import 'package:peggy/presentation/screens/feature_center_screen.dart';
import 'package:peggy/presentation/widgets/context_aware_empty_state.dart';
import 'package:peggy/presentation/widgets/dynamic_asset_download_hud.dart';
import 'package:peggy/presentation/widgets/fast_transaction_templates_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OfflineSyncService _syncService = OfflineSyncService();

  Future<void> _triggerOfflineSync() async {
    // If there are unresolved conflicts awaiting review, open the conflict preview modal directly
    if (_syncService.conflictCount.value > 0) {
      await SyncConflictPreviewModal.show(context, syncService: _syncService);
      _loadData();
      return;
    }

    final count = await _syncService.syncPendingOperations();
    if (mounted) {
      if (_syncService.conflictCount.value > 0) {
        // Show conflict preview modal if new conflicts are detected
        await SyncConflictPreviewModal.show(context, syncService: _syncService);
      } else {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(count > 0
                ? '${l10n?.syncedOfflineOperations ?? "Synced offline operations"} ($count)'
                : (l10n?.allTransactionsUpToDate ?? 'All transactions up to date')),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      _loadData();
    }
  }

  Future<void> _scanQris() async {
    final result = await Navigator.push<QrisData>(
      context,
      MaterialPageRoute(builder: (context) => const QrisScannerScreen()),
    );
    if (result != null && mounted) {
      _showQrisPaymentSheet(result);
    }
  }

  void _showQrisPaymentSheet(QrisData qris) {
    final amountController = TextEditingController(
      text: qris.amount != null ? qris.amount!.toStringAsFixed(0) : '',
    );
    final pockets = _pocketService.getAll();
    final bankLauncher = BankLauncherService();

    // Auto-match pocket if QRIS acquirer is recognized
    String? selectedPocketId;
    if (qris.acquirerInstitutionId != null) {
      final matched = pockets.cast<Pocket?>().firstWhere(
        (p) => p != null && (p.institutionId == qris.acquirerInstitutionId ||
               p.name.toLowerCase().contains(qris.acquirerName?.toLowerCase() ?? '')),
        orElse: () => null,
      );
      if (matched != null) {
        selectedPocketId = matched.id;
      }
    }
    selectedPocketId ??= pockets.isNotEmpty ? pockets.first.id : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentPocket = pockets.cast<Pocket?>().firstWhere(
            (p) => p != null && p.id == selectedPocketId,
            orElse: () => null,
          );
          final bankApp = bankLauncher.getAppForInstitution(currentPocket?.institutionId) ??
                          bankLauncher.findAppByKeyword(currentPocket?.name);

          return Padding(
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.qr_code_2, size: 28, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          'QRIS Payment',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: qris.isDynamic ? Colors.green.withOpacity(0.12) : Colors.orange.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        qris.isDynamic ? 'Dynamic QR (Fixed)' : 'Static QR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: qris.isDynamic ? Colors.green.shade800 : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  qris.merchantName ?? 'Merchant',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (qris.merchantCity != null || qris.acquirerName != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (qris.acquirerName != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            qris.acquirerName!,
                            style: const TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (qris.merchantCity != null)
                        Text(qris.merchantCity!, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Payment Amount',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (pockets.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: selectedPocketId,
                    decoration: const InputDecoration(
                      labelText: 'Pay from Pocket',
                      border: OutlineInputBorder(),
                    ),
                    items: pockets
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text('${p.name} (Rp ${p.balance.toStringAsFixed(0)})'),
                            ))
                        .toList(),
                    onChanged: (val) => setSheetState(() => selectedPocketId = val),
                  ),
                const SizedBox(height: 20),
                if (bankApp != null) ...[
                  ElevatedButton.icon(
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text.trim());
                      if (amt == null || amt <= 0) return;
                      Navigator.pop(ctx);
                      await _saveQrisTransaction(qris, amt, selectedPocketId, bankApp: bankApp);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: bankApp.brandColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.launch, size: 18),
                    label: Text('Pay with ${bankApp.displayName} (Open App)'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text.trim());
                      if (amt == null || amt <= 0) return;
                      Navigator.pop(ctx);
                      await _saveQrisTransaction(qris, amt, selectedPocketId);
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Log in Peggy Only (No Bank Launch)'),
                  ),
                ] else ...[
                  ElevatedButton(
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text.trim());
                      if (amt == null || amt <= 0) return;
                      Navigator.pop(ctx);
                      await _saveQrisTransaction(qris, amt, selectedPocketId);
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Confirm Payment'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _saveQrisTransaction(QrisData qris, double amt, String? pocketId, {BankAppInfo? bankApp}) async {
    final pIdInt = pocketId != null ? int.tryParse(pocketId) : null;
    try {
      await _service.addTransaction(
        Transaction(
          id: '',
          title: 'QRIS - ${qris.merchantName ?? "Merchant"}',
          amount: amt,
          type: TransactionType.expense,
          category: qris.getSuggestedCategory(),
          pocketId: pIdInt,
          date: DateTime.now(),
          description: 'QRIS payment to ${qris.merchantName} (${qris.merchantCity ?? ""})',
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paid Rp ${amt.toStringAsFixed(0)} via QRIS (${qris.merchantName})')),
        );
        _loadData();
      }

      if (bankApp != null && mounted) {
        await BankLauncherService().showPaymentHandoffSheet(
          context: context,
          bankApp: bankApp,
          amount: amt,
          merchant: qris.merchantName,
          billNumber: qris.billNumber,
          isQris: true,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment recorded offline: $e')),
        );
        _loadData();
      }
    }
  }

  final TransactionService _service = TransactionService();
  final PocketService _pocketService = PocketService();
  final SupabaseAuthService _authService = SupabaseAuthService();
  final DashboardCustomizationService _customizationService = DashboardCustomizationService();
  final MoneyAvailabilityService _availabilityService = MoneyAvailabilityService();
  late DateTime _currentMonth;
  int _currentTabIndex = 0;
  bool _isLoading = false;
  TransactionType? _filterType; // null = show all
  int? _selectedPocketFilter; // null = show all pockets
  PocketType? _filterPocketType; // null = all pocket types
  String? _selectedCategoryFilter; // null = all categories
  bool _filterHasReceipt = false; // true = only transactions with attached receipt
  final Set<String> _selectedTags = {};
  TagMatchMode _tagMatchMode = TagMatchMode.any;
  double? _filterMinAmount; // null = no lower bound
  double? _filterMaxAmount; // null = no upper bound
  String? _filterAmountLabel; // label for the active range chip
  int _displayedTxCount = 10;

  static const String _prefKeyFilterPocketType = 'home_filter_pocket_type';
  static const String _prefKeyFilterHasReceipt = 'home_filter_has_receipt';

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime.now();
    _customizationService.loadConfiguration();
    _loadFilterPreferences();
    _loadData();
    ColdStartService().schedulePreWarm();
    BackgroundConnectivityListener().addOnSyncCompletedCallback(_handleBackgroundSyncCompleted);
  }

  Future<void> _loadFilterPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPocketTypeName = prefs.getString(_prefKeyFilterPocketType);
    final savedHasReceipt = prefs.getBool(_prefKeyFilterHasReceipt) ?? false;
    if (mounted) {
      setState(() {
        _filterHasReceipt = savedHasReceipt;
        if (savedPocketTypeName != null) {
          _filterPocketType = PocketType.values
              .where((e) => e.name == savedPocketTypeName)
              .firstOrNull;
        }
      });
    }
  }

  void _setFilterPocketType(PocketType? type) {
    setState(() {
      _filterPocketType = type;
      _displayedTxCount = 10;
    });
    SharedPreferences.getInstance().then((prefs) {
      if (type == null) {
        prefs.remove(_prefKeyFilterPocketType);
      } else {
        prefs.setString(_prefKeyFilterPocketType, type.name);
      }
    });
  }

  void _setFilterHasReceipt(bool value) {
    setState(() {
      _filterHasReceipt = value;
      _displayedTxCount = 10;
    });
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool(_prefKeyFilterHasReceipt, value);
    });
  }

  void _clearAllActiveFilters() {
    setState(() {
      _filterType = null;
      _selectedPocketFilter = null;
      _selectedCategoryFilter = null;
      _selectedTags.clear();
      _filterMinAmount = null;
      _filterMaxAmount = null;
      _filterAmountLabel = null;
      _displayedTxCount = 10;
    });
    _setFilterPocketType(null);
    _setFilterHasReceipt(false);
  }

  bool get _hasActiveFilters =>
      _filterType != null ||
      _selectedPocketFilter != null ||
      _filterPocketType != null ||
      _selectedCategoryFilter != null ||
      _selectedTags.isNotEmpty ||
      _filterHasReceipt ||
      _filterMinAmount != null ||
      _filterMaxAmount != null;

  int get _activeFilterCount {
    int count = 0;
    if (_filterType != null) count++;
    if (_selectedPocketFilter != null) count++;
    if (_filterPocketType != null) count++;
    if (_selectedCategoryFilter != null) count++;
    if (_selectedTags.isNotEmpty) count += _selectedTags.length;
    if (_filterHasReceipt) count++;
    if (_filterMinAmount != null || _filterMaxAmount != null) count++;
    return count;
  }

  void _handleBackgroundSyncCompleted(int syncedCount, int conflictCount) {
    if (!mounted) return;
    if (conflictCount > 0) {
      SyncConflictPreviewModal.show(context, syncService: _syncService);
    }
    _loadData();
  }

  @override
  void dispose() {
    BackgroundConnectivityListener().removeOnSyncCompletedCallback(_handleBackgroundSyncCompleted);
    super.dispose();
  }

  Future<void> _openCustomizeDashboard() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const CustomizeDashboardScreen(),
      ),
    );
    if (changed == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      await _service.initialize();
      await _pocketService.initialize().timeout(
        const Duration(milliseconds: 300),
        onTimeout: () => null,
      );
      await _availabilityService.recalculate().timeout(
        const Duration(milliseconds: 300),
        onTimeout: () => _availabilityService.currentSummary,
      );
    } catch (_) {
      // Graceful offline fallback
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showTagFilter() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Filter by #Tag', style: TextStyle(fontWeight: FontWeight.bold)),
              TagFilterBar(
                availableTags: _service.getAllTags(),
                selected: _selectedTags,
                matchMode: _tagMatchMode,
                onMatchModeChanged: (mode) {
                  setState(() => _tagMatchMode = mode);
                  updateSheet(() {});
                },
                onToggle: (tag) {
                  setState(() {
                    if (!_selectedTags.remove(tag)) _selectedTags.add(tag);
                    _displayedTxCount = 10;
                  });
                  updateSheet(() {});
                },
              ),
              TextButton(onPressed: () {
                setState(() => _selectedTags.clear());
                updateSheet(() {});
              }, child: const Text('Clear tags')),
            ]),
          ),
        ),
      ),
    );
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      _displayedTxCount = 10;
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      _displayedTxCount = 10;
    });
  }

  void _resetToCurrentMonth() {
    setState(() {
      _currentMonth = DateTime.now();
      _displayedTxCount = 10;
    });
  }

  void _showCategoryFilterSheet() {
    final categories = CategoryManager.getAllCategories();
    final l10n = AppLocalizations.of(context);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Filter by Category',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (_selectedCategoryFilter != null)
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _selectedCategoryFilter = null;
                        _displayedTxCount = 10;
                      });
                    },
                    child: const Text('Reset'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      selected: _selectedCategoryFilter == null,
                      label: const Text('All Categories'),
                      onSelected: (_) {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedCategoryFilter = null;
                          _displayedTxCount = 10;
                        });
                      },
                    ),
                    ...categories.map((cat) {
                      final isSelected = _selectedCategoryFilter == cat.id;
                      return FilterChip(
                        avatar: CategoryIcon(category: cat, color: isSelected ? Colors.white : cat.color, size: 16),
                        selected: isSelected,
                        label: Text(l10n != null ? cat.getName(l10n) : cat.id),
                        onSelected: (_) {
                          Navigator.pop(ctx);
                          setState(() {
                            _selectedCategoryFilter = cat.id;
                            _displayedTxCount = 10;
                          });
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAmountRangeFilterSheet() async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final result = await AmountRangeFilterSheet.show(
      context,
      initialMin: _filterMinAmount,
      initialMax: _filterMaxAmount,
      initialLabel: _filterAmountLabel,
      currencyCode: themeProvider.currency,
    );

    if (result != null && mounted) {
      setState(() {
        if (result.isCleared) {
          _filterMinAmount = null;
          _filterMaxAmount = null;
          _filterAmountLabel = null;
        } else {
          _filterMinAmount = result.minAmount;
          _filterMaxAmount = result.maxAmount;
          _filterAmountLabel = result.label;
        }
        _displayedTxCount = 10;
      });
    }
  }

  void _navigateToAddTransaction({Transaction? existing, TransactionType? type}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          transaction: existing,
          initialType: type,
          initialPocketId: _selectedPocketFilter,
        ),
      ),
    ).then((_) => _loadData());
  }

  void _showTransferSheet() {
    final pockets = _pocketService.getAll();
    if (pockets.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need at least 2 pockets to make a transfer. Add another pocket first!'),
        ),
      );
      return;
    }

    String fromPocketId = pockets[0].id;
    String toPocketId = pockets[1].id;
    final amountController = TextEditingController();
    final notesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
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
                      color: Colors.blue.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.swap_horiz, color: Colors.blue, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Transfer Between Pockets',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: fromPocketId,
                decoration: const InputDecoration(
                  labelText: 'From Pocket',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.arrow_upward, color: Colors.red),
                ),
                items: pockets
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (Rp ${p.balance.toStringAsFixed(0)})'),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setSheetState(() {
                      fromPocketId = val;
                      if (fromPocketId == toPocketId) {
                        toPocketId = pockets.firstWhere((p) => p.id != fromPocketId).id;
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: toPocketId,
                decoration: const InputDecoration(
                  labelText: 'To Pocket',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.arrow_downward, color: Colors.green),
                ),
                items: pockets
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (Rp ${p.balance.toStringAsFixed(0)})'),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setSheetState(() {
                      toPocketId = val;
                      if (toPocketId == fromPocketId) {
                        fromPocketId = pockets.firstWhere((p) => p.id != toPocketId).id;
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Transfer Amount',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'e.g. Monthly savings, ATM withdrawal',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final amt = double.tryParse(amountController.text.trim());
                  if (amt == null || amt <= 0) return;
                  if (fromPocketId == toPocketId) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Source and destination pockets must be different.')),
                    );
                    return;
                  }
                  final fromPocket = pockets.firstWhere((p) => p.id == fromPocketId);
                  final toPocket = pockets.firstWhere((p) => p.id == toPocketId);

                  // Biometric Step-Up Authentication for High-Value Transfers
                  if (StepUpAuthService().isStepUpRequiredForAmount(amt)) {
                    final authorized = await StepUpAuthService().promptStepUpAuthentication(
                      context: ctx,
                      amount: amt,
                      actionDescription: 'Transfer from ${fromPocket.name} to ${toPocket.name}',
                      pocketName: fromPocket.name,
                    );
                    if (!authorized) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Transfer requires step-up authorization.'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                      return;
                    }
                  }

                  Navigator.pop(ctx);

                  final note = notesController.text.trim();
                  final now = DateTime.now();

                  // Record outgoing transfer
                  await _service.addTransaction(
                    Transaction(
                      id: '',
                      title: 'Transfer to ${toPocket.name}',
                      amount: amt,
                      type: TransactionType.expense,
                      category: 'transfer',
                      date: now,
                      pocketId: int.tryParse(fromPocket.id),
                      description: note.isNotEmpty ? note : 'Transfer to ${toPocket.name}',
                    ),
                  );
                  // Record incoming transfer
                  await _service.addTransaction(
                    Transaction(
                      id: '',
                      title: 'Transfer from ${fromPocket.name}',
                      amount: amt,
                      type: TransactionType.income,
                      category: 'transfer',
                      date: now,
                      pocketId: int.tryParse(toPocket.id),
                      description: note.isNotEmpty ? note : 'Transfer from ${fromPocket.name}',
                    ),
                  );

                  // Update pocket balances
                  await _pocketService.updatePocket(
                    fromPocket.copyWith(balance: fromPocket.balance - amt),
                  );
                  await _pocketService.updatePocket(
                    toPocket.copyWith(balance: toPocket.balance + amt),
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Transferred Rp ${amt.toStringAsFixed(0)} from ${fromPocket.name} to ${toPocket.name}')),
                    );
                    _loadData();
                  }
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Confirm Transfer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTabChanged(int index) {
    setState(() {
      _currentTabIndex = index;
    });
  }

  void _refreshTransactions() => _loadData();

  Future<void> _handleSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)?.signOut ?? 'Sign Out'),
        content: Text(
          AppLocalizations.of(context)?.signOutConfirm ?? 'Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)?.cancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)?.signOut ?? 'Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        _syncService.resetSession();
        _service.clearAll();
        await _authService.signOut();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/auth');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
        }
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  @override
  Widget build(BuildContext context) {
    return RealtimeToastOverlay(
      child: Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: Colors.white.withOpacity(0.15),
              child: const Icon(Icons.person, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _getGreeting(),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  AppLocalizations.of(context)?.appTitle ?? 'Peggy',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome, color: Colors.purpleAccent),
            tooltip: 'Peggy AI Copilot',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan QRIS',
            onPressed: _scanQris,
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _syncService.isSyncing,
            builder: (context, syncing, _) {
              if (syncing) {
                return const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              return ValueListenableBuilder<int>(
                valueListenable: _syncService.pendingCount,
                builder: (context, count, _) {
                  return ValueListenableBuilder<int>(
                    valueListenable: _syncService.conflictCount,
                    builder: (context, conflicts, _) {
                      return ValueListenableBuilder<SyncStatus>(
                        valueListenable: _syncService.syncStatus,
                        builder: (context, status, _) {
                          IconData icon = Icons.cloud_done_outlined;
                          Color? iconColor = Colors.grey[600];
                          String tooltip = 'All transactions synced';

                          if (conflicts > 0) {
                            icon = Icons.sync_problem;
                            iconColor = Colors.amber;
                            tooltip = '$conflicts sync conflicts require review (tap to review)';
                          } else if (count > 0 || status == SyncStatus.pending) {
                            icon = Icons.sync;
                            iconColor = Colors.orange;
                            tooltip = '$count changes pending sync (tap to sync)';
                          } else if (status == SyncStatus.failed) {
                            icon = Icons.sync_problem;
                            iconColor = Colors.redAccent;
                            tooltip = 'Sync issue (tap to retry)';
                          }

                          final totalBadge = conflicts > 0 ? conflicts : count;

                          return IconButton(
                            icon: Badge(
                              isLabelVisible: totalBadge > 0,
                              label: Text('$totalBadge'),
                              backgroundColor: conflicts > 0 ? Colors.amber : Colors.orange,
                              child: Icon(icon, color: iconColor),
                            ),
                            tooltip: tooltip,
                            onPressed: _triggerOfflineSync,
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
          IconButton(
            key: const ValueKey('home_advanced_search_button'),
            icon: const Icon(Icons.search),
            tooltip: 'Advanced Search',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdvancedSearchScreen()),
              ).then((_) => _loadData());
            },
          ),
          const NotificationBellButton(),
          IconButton(
            key: const ValueKey('home_customize_dashboard_button'),
            icon: const Icon(Icons.dashboard_customize_outlined),
            tooltip: 'Customize Dashboard',
            onPressed: _openCustomizeDashboard,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (String value) {
              if (value == 'settings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              } else if (value == 'contacts') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ContactsScreen(),
                  ),
                );
              } else if (value == 'recurring') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RecurringScreen(),
                  ),
                );
              } else if (value == 'reconciliation') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BalanceReconciliationScreen(),
                  ),
                ).then((_) => _loadData());
              } else if (value == 'bill_splitter') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BillSplitterScreen(),
                  ),
                );
              } else if (value == 'customize_dashboard') {
                _openCustomizeDashboard();
              } else if (value == 'sign_out') {
                _handleSignOut();
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'bill_splitter',
                child: Row(
                  children: const [
                    Icon(Icons.receipt_long, size: 20, color: Color(0xFF7E22CE)),
                    SizedBox(width: 12),
                    Text('Bill Splitter & QRIS'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'customize_dashboard',
                child: Row(
                  children: const [
                    Icon(Icons.dashboard_customize_outlined, size: 20, color: Color(0xFF2563EB)),
                    SizedBox(width: 12),
                    Text('Customize Dashboard'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'reconciliation',
                child: Row(
                  children: const [
                    Icon(Icons.fact_check_outlined, size: 20, color: Color(0xFF2563EB)),
                    SizedBox(width: 12),
                    Text('Balance Reconciliation'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'contacts',
                child: Row(
                  children: const [
                    Icon(Icons.people_outline, size: 20),
                    SizedBox(width: 12),
                    Text('Contacts & Friends'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'settings',
                child: Row(
                  children: [
                    const Icon(Icons.settings, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      AppLocalizations.of(context)?.settingsTitle ?? 'Settings',
                    ),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'recurring',
                child: Row(
                  children: [
                    const Icon(Icons.repeat, size: 20),
                    const SizedBox(width: 12),
                    Text(AppLocalizations.of(context)?.recurringTitle ?? 'Recurring'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'sign_out',
                child: Row(
                  children: [
                    const Icon(Icons.logout, size: 20, color: Colors.red),
                    const SizedBox(width: 12),
                    Text(AppLocalizations.of(context)?.signOut ?? 'Sign Out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddTransaction(),
        backgroundColor: AppColors.primaryNavy,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      body: Column(
        children: [
          const ConnectivityStatusBanner(),
          const DynamicAssetDownloadHud(),
          Expanded(child: _buildTabContent(_currentTabIndex)),
        ],
      ),

      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        elevation: 5,
        child: BottomNavbar(
          currentIndex: _currentTabIndex,
          onTabChanged: _onTabChanged,
        ),
      ),
    ),
    );
  }

  Widget _buildTabContent(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return _buildDashboard();
      case 1:
        return const PocketScreen();
      case 2:
        return const CalendarScreen();
      case 3:
        return const InsightsScreen();
      default:
        return _buildDashboard();
    }
  }

  Widget _buildDashboard() {
    final l10n = AppLocalizations.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final symbol = themeProvider.currencySymbol;
    final pockets = _pocketService.getAll();
    final totalPocketBalance = _pocketService.getTotalBalance();
    final ledgerBalance = _service.getBalance();
    final totalBalance = pockets.isNotEmpty ? totalPocketBalance : ledgerBalance;

    final income = _service.getTotalIncome(_currentMonth);
    final expense = _service.getTotalExpense(_currentMonth);
    final allMonthTx = _service.getMonthTransactions(_currentMonth);

    final pocketTypes = <int, PocketType>{
      for (final p in pockets)
        if (int.tryParse(p.id) != null) int.parse(p.id): p.type,
    };

    final pocketTypeStats = <PocketType?, (int, double)>{};
    for (final pt in [null, PocketType.cash, PocketType.bank, PocketType.ewallet]) {
      final txs = allMonthTx
          .where((t) => TransactionSearchFilter.matchesPocketType(t, pt, pocketTypes))
          .toList();
      final count = txs.length;
      final net = txs.fold<double>(0.0, (sum, t) => sum + (t.isIncome ? t.amount : -t.amount));
      pocketTypeStats[pt] = (count, net);
    }

    final receiptCount = allMonthTx
        .where((t) => t.attachmentUrl != null && t.attachmentUrl!.isNotEmpty)
        .length;

    // Apply type, pocket, category, and amount filters
    var filteredTx = allMonthTx;
    if (_filterType != null) {
      filteredTx = filteredTx.where((t) => t.type == _filterType).toList();
    }
    if (_selectedPocketFilter != null) {
      filteredTx = filteredTx.where((t) => t.pocketId == _selectedPocketFilter).toList();
    }
    if (_filterPocketType != null) {
      filteredTx = filteredTx
          .where((t) => TransactionSearchFilter.matchesPocketType(t, _filterPocketType, pocketTypes))
          .toList();
    }
    if (_selectedCategoryFilter != null) {
      filteredTx = filteredTx.where((t) => t.category == _selectedCategoryFilter).toList();
    }
    if (_selectedTags.isNotEmpty) {
      final tagFilter = TransactionSearchFilter(tags: _selectedTags, tagMatchMode: _tagMatchMode);
      filteredTx = filteredTx.where((tx) => tagFilter.matches(tx)).toList();
    }
    if (_filterHasReceipt) {
      filteredTx = filteredTx
          .where((t) => t.attachmentUrl != null && t.attachmentUrl!.isNotEmpty)
          .toList();
    }
    if (_filterMinAmount != null) {
      filteredTx = filteredTx.where((t) => t.amount >= _filterMinAmount!).toList();
    }
    if (_filterMaxAmount != null) {
      filteredTx = filteredTx.where((t) => t.amount <= _filterMaxAmount!).toList();
    }

    final totalTxCount = filteredTx.length;
    final displayedTx = filteredTx.take(_displayedTxCount).toList();
    final hasMoreTx = totalTxCount > _displayedTxCount;

    final isCurrentMonth = _currentMonth.year == DateTime.now().year && _currentMonth.month == DateTime.now().month;

    // Per-pocket breakdown by pocket type
    final cashTotal = pockets.where((p) => p.type == PocketType.cash).fold(0.0, (s, p) => s + p.balance);
    final bankTotal = pockets.where((p) => p.type == PocketType.bank).fold(0.0, (s, p) => s + p.balance);
    final ewalletTotal = pockets.where((p) => p.type == PocketType.ewallet).fold(0.0, (s, p) => s + p.balance);

    return _isLoading
        ? const SkeletonDashboard()
        : RefreshIndicator(
            onRefresh: _loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 100),
              child: ValueListenableBuilder<List<DashboardWidgetItem>>(
                valueListenable: _customizationService.widgetConfigNotifier,
                builder: (context, activeWidgets, _) {
                  final enabledWidgets = activeWidgets.where((w) => w.isEnabled).toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in enabledWidgets)
                        _buildConfiguredWidget(
                          item.type,
                          pockets: pockets,
                          totalBalance: totalBalance,
                          symbol: symbol,
                          income: income,
                          expense: expense,
                          cashTotal: cashTotal,
                          bankTotal: bankTotal,
                          ewalletTotal: ewalletTotal,
                          filteredTx: filteredTx,
                          displayedTx: displayedTx,
                          totalTxCount: totalTxCount,
                          hasMoreTx: hasMoreTx,
                          isCurrentMonth: isCurrentMonth,
                          l10n: l10n,
                        ),
                      _buildCustomizeDashboardFooter(activeWidgets.length, enabledWidgets.length),
                    ],
                  );
                },
              ),
            ),
          );
  }

  Widget _buildConfiguredWidget(
    DashboardWidgetType type, {
    required List<Pocket> pockets,
    required double totalBalance,
    required String symbol,
    required double income,
    required double expense,
    required double cashTotal,
    required double bankTotal,
    required double ewalletTotal,
    required List<Transaction> filteredTx,
    required List<Transaction> displayedTx,
    required int totalTxCount,
    required bool hasMoreTx,
    required bool isCurrentMonth,
    required AppLocalizations? l10n,
  }) {
    switch (type) {
      case DashboardWidgetType.balanceSummary:
        return _buildBalanceSummarySection(
          pockets: pockets,
          totalBalance: totalBalance,
          symbol: symbol,
          income: income,
          expense: expense,
          cashTotal: cashTotal,
          bankTotal: bankTotal,
          ewalletTotal: ewalletTotal,
          l10n: l10n,
        );
      case DashboardWidgetType.quickActions:
        return _buildQuickActionsSection(l10n);
      case DashboardWidgetType.fastTemplates:
        return FastTransactionTemplatesCard(
          pockets: pockets,
          onTransactionLogged: _loadData,
        );
      case DashboardWidgetType.featureShortcuts:
        return _buildFeatureShortcutsSection();
      case DashboardWidgetType.economicPulse:
        return FeatureRegistry().isModuleActive('financial_news')
            ? const EconomicPulseCard()
            : const SizedBox.shrink();
      case DashboardWidgetType.dailyItemPrices:
        return FeatureRegistry().isModuleActive('financial_intelligence')
            ? const DailyPriceTickerCard()
            : const SizedBox.shrink();
      case DashboardWidgetType.pocketsCarousel:
        return _buildPocketsSection(context, pockets, symbol, totalBalance, l10n);
      case DashboardWidgetType.insightsPreview:
        return _buildInsightsPreview(context, _currentMonth, income, expense, symbol, l10n);
      case DashboardWidgetType.investmentPortfolio:
        return FeatureRegistry().isModuleActive('financial_intelligence')
            ? const PortfolioDashboardCard()
            : const SizedBox.shrink();
      case DashboardWidgetType.monthlyTransactions:
        return _buildTransactionsSection(
          filteredTx: filteredTx,
          displayedTx: displayedTx,
          totalTxCount: totalTxCount,
          hasMoreTx: hasMoreTx,
          isCurrentMonth: isCurrentMonth,
          pockets: pockets,
          l10n: l10n,
        );
    }
  }

  Widget _buildBalanceSummarySection({
    required List<Pocket> pockets,
    required double totalBalance,
    required String symbol,
    required double income,
    required double expense,
    required double cashTotal,
    required double bankTotal,
    required double ewalletTotal,
    required AppLocalizations? l10n,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primaryNavy,
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined, color: Colors.white70, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    l10n?.totalBalance ?? 'Total Balance',
                    style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: PeepShieldService().isHiddenNotifier,
                    builder: (context, isHidden, _) {
                      return InkWell(
                        onTap: () {
                          if (!PeepShieldService().isEnabled) {
                            PeepShieldService().setEnabled(true);
                          }
                          if (isHidden) {
                            PeepShieldService().reveal();
                          } else {
                            PeepShieldService().hide();
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            isHidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      );
                    },
                  ),
                  if (pockets.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${pockets.length} Pockets',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$symbol ${PeepMask.fmt(NumberFormat('#,###'), totalBalance)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          if (pockets.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildPocketTypePill(Icons.payments, 'Cash', cashTotal, symbol),
                  Container(width: 1, height: 18, color: Colors.white24),
                  _buildPocketTypePill(Icons.account_balance, 'Bank', bankTotal, symbol),
                  Container(width: 1, height: 18, color: Colors.white24),
                  _buildPocketTypePill(Icons.smartphone, 'E-Wallet', ewalletTotal, symbol),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.green.withOpacity(0.25),
                      child: const Icon(Icons.arrow_downward, color: Colors.greenAccent, size: 16),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.income ?? 'Income',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                        Text(
                          '+$symbol ${PeepMask.fmt(NumberFormat('#,###'), income)}',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.red.withOpacity(0.25),
                      child: const Icon(Icons.arrow_upward, color: Colors.redAccent, size: 16),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.expense ?? 'Expense',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                        Text(
                          '-$symbol ${PeepMask.fmt(NumberFormat('#,###'), expense)}',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Money Availability Engine ("Safe-to-Spend") Banner
          const SizedBox(height: 14),
          InkWell(
            onTap: () => MoneyAvailabilitySheet.show(context, currencySymbol: symbol),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.shield_outlined, color: Colors.greenAccent, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ValueListenableBuilder<MoneyAvailabilitySummary>(
                      valueListenable: _availabilityService.availabilityNotifier,
                      builder: (context, avail, _) {
                        final safeAmt = avail.safeToSpend;
                        final committedAmt = avail.totalCommittedFunds;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Safe to Spend',
                                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$symbol ${PeepMask.fmt(NumberFormat('#,###'), safeAmt)}',
                                  style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Text(
                              '$symbol ${PeepMask.fmt(NumberFormat('#,###'), committedAmt)} committed (bills & savings) • Tap breakdown',
                              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 10),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white70, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsSection(AppLocalizations? l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder, width: 0.9),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    '1-tap entry',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildActionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Transfer',
                  color: AppColors.primaryCobalt,
                  onTap: _showTransferSheet,
                ),
                _buildActionButton(
                  icon: Icons.remove_circle_outline_rounded,
                  label: l10n?.expense ?? 'Expense',
                  color: AppColors.expenseRed,
                  onTap: () => _navigateToAddTransaction(type: TransactionType.expense),
                ),
                _buildActionButton(
                  icon: Icons.add_circle_outline_rounded,
                  label: l10n?.income ?? 'Income',
                  color: AppColors.incomeGreen,
                  onTap: () => _navigateToAddTransaction(type: TransactionType.income),
                ),
                _buildActionButton(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'QRIS',
                  color: const Color(0xFF0F766E),
                  onTap: _scanQris,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureShortcutsSection() {
    return ListenableBuilder(
      listenable: FeatureRegistry(),
      builder: (context, _) {
        final registry = FeatureRegistry();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildMiniFeaturePill(
                  icon: Icons.auto_awesome,
                  label: 'AI Copilot',
                  color: Colors.deepPurple,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen())),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.pie_chart,
                  label: 'Budgets',
                  color: Colors.purple,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetGoalScreen())),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.shield_outlined,
                  label: 'Availability',
                  color: Colors.green.shade700,
                  onTap: () => MoneyAvailabilitySheet.show(context, currencySymbol: Provider.of<ThemeProvider>(context, listen: false).currencySymbol),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.extension_rounded,
                  label: 'Packs',
                  color: const Color(0xFF0F766E),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeatureCenterScreen())),
                ),
                if (registry.isModuleActive('aquascape')) ...[
                  const SizedBox(width: 8),
                  _buildMiniFeaturePill(
                    icon: Icons.water,
                    label: 'Aquascape',
                    color: Colors.teal,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AquascapeScreen())),
                  ),
                ],
                if (registry.isModuleActive('financial_learning')) ...[
                  const SizedBox(width: 8),
                  _buildMiniFeaturePill(
                    icon: Icons.school,
                    label: 'Learn',
                    color: Colors.indigo,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EducationPathScreen())),
                  ),
                ],
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.emoji_events_rounded,
                  label: 'Badges',
                  color: const Color(0xFFF59E0B),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementsScreen())),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.repeat,
                  label: 'Recurring',
                  color: Colors.amber.shade800,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecurringScreen())),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.receipt_long,
                  label: AppLocalizations.of(context)!.billsTitle,
                  color: Colors.deepPurple,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BillManagerScreen())),
                ),
                if (registry.isModuleActive('financial_intelligence')) ...[
                  const SizedBox(width: 8),
                  _buildMiniFeaturePill(
                    icon: Icons.currency_exchange,
                    label: 'Rates',
                    color: Colors.blueAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CurrencyExchangeScreen())),
                  ),
                ],
                if (registry.isModuleActive('financial_news')) ...[
                  const SizedBox(width: 8),
                  _buildMiniFeaturePill(
                    icon: Icons.newspaper_rounded,
                    label: 'News',
                    color: Colors.orange.shade800,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EconomyNewsScreen())),
                  ),
                ],
                if (registry.isModuleActive('financial_intelligence')) ...[
                  const SizedBox(width: 8),
                  _buildMiniFeaturePill(
                    icon: Icons.price_change_rounded,
                    label: 'Prices',
                    color: Colors.teal.shade700,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyItemPriceScreen())),
                  ),
                ],
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.auto_graph_rounded,
                  label: 'Simulate',
                  color: Colors.teal,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WhatIfSimulationScreen())),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.speed_rounded,
                  label: 'Credit',
                  color: Colors.indigo.shade600,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditScoreScreen())),
                ),
                const SizedBox(width: 8),
                _buildMiniFeaturePill(
                  icon: Icons.groups_rounded,
                  label: 'Shared',
                  color: Colors.purple.shade600,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SharedWalletHubScreen())),
                ),
                if (registry.isModuleActive('financial_intelligence')) ...[
                  const SizedBox(width: 8),
                  _buildMiniFeaturePill(
                    icon: Icons.candlestick_chart_rounded,
                    label: 'Invest',
                    color: const Color(0xFF3B82F6),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InvestmentPortfolioScreen())),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransactionsSection({
    required List<Transaction> filteredTx,
    required List<Transaction> displayedTx,
    required int totalTxCount,
    required bool hasMoreTx,
    required bool isCurrentMonth,
    required List<Pocket> pockets,
    required AppLocalizations? l10n,
  }) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currency = themeProvider.currency;
    final amountPresets = CurrencyAmountHelper.getPresetRanges(currency);
    final hasAmountFilter = _filterMinAmount != null || _filterMaxAmount != null;

    final pocketTypes = <int, PocketType>{
      for (final p in pockets)
        if (int.tryParse(p.id) != null) int.parse(p.id): p.type,
    };

    final allMonthTx = _service.getMonthTransactions(_currentMonth);

    final pocketTypeStats = <PocketType?, (int, double)>{};
    for (final pt in [null, PocketType.cash, PocketType.bank, PocketType.ewallet]) {
      final txs = allMonthTx
          .where((t) => TransactionSearchFilter.matchesPocketType(t, pt, pocketTypes))
          .toList();
      final count = txs.length;
      final net = txs.fold<double>(0.0, (sum, t) => sum + (t.isIncome ? t.amount : -t.amount));
      pocketTypeStats[pt] = (count, net);
    }

    final receiptCount = allMonthTx
        .where((t) => t.attachmentUrl != null && t.attachmentUrl!.isNotEmpty)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        _buildMonthNavigationHeader(context, _currentMonth, isCurrentMonth, filteredTx.length),
        if (_selectedPocketFilter != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.filter_alt, size: 16, color: Colors.blue),
                      const SizedBox(width: 6),
                      Text(
                        'Filtered by: ${_getPocketName(_selectedPocketFilter!, pockets)}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blue.shade900),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => setState(() => _selectedPocketFilter = null),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.close, size: 16, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  key: const ValueKey('filter_chip_all'),
                  label: l10n?.filterAll ?? 'All',
                  selected: _filterType == null,
                  onTap: () => setState(() {
                    _filterType = null;
                    _displayedTxCount = 10;
                  }),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  key: const ValueKey('filter_chip_income'),
                  label: l10n?.income ?? 'Income',
                  dotColor: AppColors.incomeGreen,
                  selected: _filterType == TransactionType.income,
                  onTap: () => setState(() {
                    _filterType = TransactionType.income;
                    _displayedTxCount = 10;
                  }),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  key: const ValueKey('filter_chip_expense'),
                  label: l10n?.expense ?? 'Expense',
                  dotColor: AppColors.expenseRed,
                  selected: _filterType == TransactionType.expense,
                  onTap: () => setState(() {
                    _filterType = TransactionType.expense;
                    _displayedTxCount = 10;
                  }),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const ValueKey('filter_chip_has_receipt'),
                  avatar: Icon(Icons.receipt_long, size: 16, color: _filterHasReceipt ? Colors.white : Colors.grey[700]),
                  label: Text(receiptCount > 0
                      ? '${l10n?.filterHasReceipt ?? 'Has Receipt'} · $receiptCount'
                      : (l10n?.filterHasReceipt ?? 'Has Receipt')),
                  selected: _filterHasReceipt,
                  showCheckmark: false,
                  selectedColor: Theme.of(context).primaryColor,
                  labelStyle: TextStyle(color: _filterHasReceipt ? Colors.white : null),
                  onSelected: (v) => _setFilterHasReceipt(v),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  key: const ValueKey('filter_chip_tags'),
                  avatar: const Icon(Icons.tag, size: 16),
                  label: Text(_selectedTags.isEmpty ? 'Tags' : 'Tags (${_selectedTags.length})'),
                  onPressed: _showTagFilter,
                ),
                const SizedBox(width: 8),
                InkWell(
                  key: const ValueKey('filter_chip_category'),
                  onTap: _showCategoryFilterSheet,
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _selectedCategoryFilter != null
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _selectedCategoryFilter != null
                            ? Theme.of(context).primaryColor
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _selectedCategoryFilter != null
                              ? CategoryManager.getCategoryById(_selectedCategoryFilter!).icon
                              : Icons.category_outlined,
                          size: 15,
                          color: _selectedCategoryFilter != null ? Colors.white : Colors.grey[700],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _selectedCategoryFilter != null
                              ? CategoryManager.getCategoryById(_selectedCategoryFilter!)
                                  .getName(l10n ?? AppLocalizations.of(context)!)
                              : (l10n?.category ?? 'Category'),
                          style: TextStyle(
                            color: _selectedCategoryFilter != null ? Colors.white : Colors.grey[700],
                            fontWeight: _selectedCategoryFilter != null ? FontWeight.w600 : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                        if (_selectedCategoryFilter != null) ...[
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => setState(() {
                              _selectedCategoryFilter = null;
                              _displayedTxCount = 10;
                            }),
                            child: const Icon(Icons.close, size: 14, color: Colors.white),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Amount Range Filter Sheet Trigger
                InkWell(
                  key: const ValueKey('filter_chip_amount'),
                  onTap: _showAmountRangeFilterSheet,
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: hasAmountFilter
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: hasAmountFilter
                            ? Theme.of(context).primaryColor
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune,
                          size: 15,
                          color: hasAmountFilter ? Colors.white : Colors.grey[700],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _filterAmountLabel ?? 'Amount Range',
                          style: TextStyle(
                            color: hasAmountFilter ? Colors.white : Colors.grey[700],
                            fontWeight: hasAmountFilter ? FontWeight.w600 : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                        if (hasAmountFilter) ...[
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => setState(() {
                              _filterMinAmount = null;
                              _filterMaxAmount = null;
                              _filterAmountLabel = null;
                              _displayedTxCount = 10;
                            }),
                            child: const Icon(Icons.close, size: 14, color: Colors.white),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // Dynamic Currency-Aware Preset Chips (< Rp 50.000, 50k-250k, 250k-1M, > 1M)
                ...amountPresets.map((preset) {
                  final isSelected = _filterMinAmount == preset.min && _filterMaxAmount == preset.max;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _FilterChip(
                      key: ValueKey('filter_chip_preset_${preset.shortLabel}'),
                      label: preset.label,
                      selected: isSelected,
                      onTap: () => setState(() {
                        if (isSelected) {
                          _filterMinAmount = null;
                          _filterMaxAmount = null;
                          _filterAmountLabel = null;
                        } else {
                          _filterMinAmount = preset.min;
                          _filterMaxAmount = preset.max;
                          _filterAmountLabel = preset.shortLabel;
                        }
                        _displayedTxCount = 10;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        PocketTypeFilterBar(
          selected: _filterPocketType,
          stats: pocketTypeStats,
          currencyCode: currency,
          onChanged: (type) => _setFilterPocketType(type),
        ),
        const SizedBox(height: 4),
        filteredTx.isEmpty
            ? (_hasActiveFilters
                ? ContextAwareEmptyState.noFilterResults(
                    key: const ValueKey('home_no_filter_results_empty_state'),
                    activeFilterCount: _activeFilterCount,
                    primaryButtonKey: const ValueKey('home_clear_active_filters_button'),
                    onClearFilters: _clearAllActiveFilters,
                    onAddTransaction: () => _navigateToAddTransaction(),
                  )
                : ContextAwareEmptyState(
                    key: const ValueKey('home_clean_month_empty_state'),
                    icon: Icons.receipt_long_outlined,
                    iconColor: AppColors.incomeGreen,
                    badgeText: 'Zero Transactions',
                    badgeColor: AppColors.incomeGreen,
                    title: 'Record First Expense',
                    subtitle:
                        'No transactions recorded for ${DateFormat('MMMM yyyy').format(_currentMonth)}. Record your first expense to begin tracking cash flow.',
                    primaryButtonLabel: 'Record First Expense',
                    primaryButtonIcon: Icons.add_circle_outline_rounded,
                    primaryButtonKey: const ValueKey('home_record_first_expense_button'),
                    onPrimaryPressed: () => _navigateToAddTransaction(),
                  ))
            : Column(
                children: [
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: displayedTx.length,
                    itemBuilder: (context, index) {
                      final tx = displayedTx[index];
                      final showDateHeader = index == 0 ||
                          !_isSameDay(tx.date, displayedTx[index - 1].date);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showDateHeader) _buildDateSectionHeader(tx.date),
                          TransactionCard(
                            transaction: tx,
                            pocketType: tx.pocketId != null ? pocketTypes[tx.pocketId] : null,
                            onTagTap: (tag) => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AdvancedSearchScreen(
                                  initialFilter: TransactionSearchFilter(tags: {tag}),
                                ),
                              ),
                            ).then((_) => _loadData()),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TransactionDetailScreen(transaction: tx),
                                ),
                              ).then((_) => _refreshTransactions());
                            },
                            onDuplicate: () async {
                              await _service.addTransaction(
                                tx.copyWith(
                                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                                  date: DateTime.now(),
                                ),
                              );
                              _refreshTransactions();
                            },
                            onDelete: () async {
                              await _service.deleteTransaction(tx.id);
                              _refreshTransactions();
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  if (hasMoreTx) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Center(
                        child: OutlinedButton.icon(
                          key: const ValueKey('load_more_transactions_button'),
                          onPressed: () {
                            setState(() {
                              _displayedTxCount += 10;
                            });
                          },
                          icon: const Icon(Icons.arrow_downward, size: 16),
                          label: Text(
                            'Load More (${totalTxCount - _displayedTxCount} remaining)',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (totalTxCount > 10)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        'Showing ${displayedTx.length} of $totalTxCount transactions',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ),
                ],
              ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildCustomizeDashboardFooter(int total, int active) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: InkWell(
        key: const ValueKey('customize_dashboard_footer_button'),
        onTap: _openCustomizeDashboard,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.dashboard_customize_outlined, size: 18, color: theme.primaryColor),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Customize Dashboard',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '$active of $total widgets active • Tap to reorder',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ],
              ),
              Icon(Icons.tune_rounded, size: 18, color: theme.primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildDateSectionHeader(DateTime date) {
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = date.year == yesterday.year && date.month == yesterday.month && date.day == yesterday.day;

    final text = isToday
        ? 'TODAY'
        : (isYesterday ? 'YESTERDAY' : DateFormat('MMM dd, yyyy').format(date).toUpperCase());

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  String _getPocketName(int pocketId, List<Pocket> pockets) {
    final match = pockets.where((p) => int.tryParse(p.id) == pocketId);
    return match.isNotEmpty ? match.first.name : 'Pocket #$pocketId';
  }

  Widget _buildPocketTypePill(IconData icon, String label, double amount, String symbol) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 14),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
            Text(
              '$symbol ${PeepMask.fmt(NumberFormat('#,###'), amount)}',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.18), width: 0.9),
              ),
              child: Center(
                child: Icon(icon, color: color, size: 24),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniFeaturePill({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPocketsSection(BuildContext context, List<Pocket> pockets, String symbol, double totalBalance, AppLocalizations? l10n) {
    if (pockets.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.account_balance_wallet, color: Colors.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.pocketsTitle ?? 'Pockets',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Track your cash, bank, & e-wallets',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () => _onTabChanged(1),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                textStyle: const TextStyle(fontSize: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Add Pocket'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    l10n?.pocketsTitle ?? 'Pockets & Accounts',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${pockets.length}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _onTabChanged(1),
                child: Row(
                  children: [
                    Text(
                      l10n?.viewAll ?? 'Manage',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 16, color: Theme.of(context).primaryColor),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: pockets.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (ctx, i) {
              if (i == 0) {
                final isAllSelected = _selectedPocketFilter == null;
                return InkWell(
                  onTap: () => setState(() => _selectedPocketFilter = null),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 130,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isAllSelected
                          ? Theme.of(context).primaryColor.withOpacity(0.08)
                          : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isAllSelected
                            ? Theme.of(context).primaryColor
                            : Colors.grey.shade200,
                        width: isAllSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(Icons.wallet, size: 18, color: isAllSelected ? Theme.of(context).primaryColor : Colors.grey.shade600),
                            if (isAllSelected)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        const Text(
                          'All Pockets',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$symbol ${PeepMask.fmt(NumberFormat('#,###'), totalBalance)}',
                          style: TextStyle(
                            color: isAllSelected ? Theme.of(context).primaryColor : Colors.grey.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final pocket = pockets[i - 1];
              final pocketIdInt = int.tryParse(pocket.id);
              final isSelected = _selectedPocketFilter != null && _selectedPocketFilter == pocketIdInt;

              IconData pocketIcon = Icons.payments;
              Color pocketColor = Colors.green;
              if (pocket.type == PocketType.bank) {
                pocketIcon = Icons.account_balance;
                pocketColor = Colors.blue;
              } else if (pocket.type == PocketType.ewallet) {
                pocketIcon = Icons.smartphone;
                pocketColor = Colors.purple;
              }

              return InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedPocketFilter = null;
                    } else {
                      _selectedPocketFilter = pocketIdInt;
                    }
                  });
                },
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 135,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? pocketColor.withOpacity(0.08)
                        : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? pocketColor : Colors.grey.shade200,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(pocketIcon, size: 18, color: pocketColor),
                          if (isSelected)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: pocketColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        pocket.name,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$symbol ${PeepMask.fmt(NumberFormat('#,###'), pocket.balance)}',
                        style: TextStyle(
                          color: isSelected ? pocketColor : Colors.grey.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsPreview(BuildContext context, DateTime month, double income, double expense, String symbol, AppLocalizations? l10n) {
    final categorySpending = _service.getSpendingByCategory(month);
    final hasExpenses = categorySpending.isNotEmpty && expense > 0;

    String? topCatName;
    IconData topCatIcon = Icons.category;
    Color topCatColor = Colors.orange;
    double topCatAmount = 0.0;
    int topCatPercent = 0;

    if (hasExpenses) {
      final sorted = categorySpending.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final top = sorted.first;
      topCatAmount = top.value;
      topCatPercent = (topCatAmount / expense * 100).round();
      final catModel = CategoryManager.getCategoryById(top.key);
      topCatName = catModel.getName(l10n ?? AppLocalizations.of(context)!);
      topCatIcon = catModel.icon;
      topCatColor = catModel.color;
    }

    final net = income - expense;
    final savingsRate = income > 0 ? ((net / income) * 100).clamp(0, 100).round() : 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.auto_awesome, color: Colors.amber.shade800, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n?.monthlyOverview ?? 'Monthly Insights',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _onTabChanged(3),
                child: Row(
                  children: [
                    Text(
                      l10n?.financialHealth ?? 'Full Insights',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 14, color: Theme.of(context).primaryColor),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasExpenses) ...[
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: topCatColor.withOpacity(0.15),
                  child: Icon(topCatIcon, color: topCatColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Top Spending: ${topCatName ?? "General"}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            '$topCatPercent% of expenses',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: topCatColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$symbol ${PeepMask.fmt(NumberFormat('#,###'), topCatAmount)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (topCatPercent / 100).clamp(0.05, 1.0),
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(topCatColor),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (income > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: net >= 0 ? Colors.green.shade50 : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      net >= 0 ? Icons.trending_up : Icons.trending_down,
                      size: 14,
                      color: net >= 0 ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        net >= 0
                            ? 'Saved $savingsRate% of income ($symbol ${PeepMask.fmt(NumberFormat('#,###'), net)})'
                            : 'Spending exceeds income by $symbol ${PeepMask.fmt(NumberFormat('#,###'), net.abs())}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: net >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.green.shade600, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No expenses recorded yet in ${DateFormat('MMMM yyyy').format(month)}. Tap "Expense" or "+" to start!',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthNavigationHeader(BuildContext context, DateTime month, bool isCurrentMonth, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                iconSize: 22,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                splashRadius: 20,
                tooltip: 'Previous Month',
                onPressed: _prevMonth,
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat('MMMM yyyy').format(month),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                iconSize: 22,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                splashRadius: 20,
                tooltip: 'Next Month',
                onPressed: _nextMonth,
              ),
            ],
          ),
          Row(
            children: [
              if (!isCurrentMonth)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: const Text('This Month', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    onPressed: _resetToCurrentMonth,
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  '$count tx',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('month_header_search_button'),
                icon: const Icon(Icons.search, size: 20),
                tooltip: 'Advanced Search',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AdvancedSearchScreen(
                        initialFilter: TransactionSearchFilter(
                          startDate: DateTime(month.year, month.month, 1),
                          endDate: DateTime(month.year, month.month + 1, 0),
                        ),
                      ),
                    ),
                  ).then((_) => _loadData());
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;

  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryNavy : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primaryNavy : AppColors.cardBorder,
            width: 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryNavy.withOpacity(0.18),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}