import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:peggy/core/utils/csv_file_export.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/core/utils/undo_snackbar.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/saved_search_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/screens/transaction_detail_screen.dart';
import 'package:peggy/presentation/widgets/advanced_filter_bottom_sheet.dart';
import 'package:peggy/presentation/widgets/pocket_type_filter_bar.dart';
import 'package:peggy/presentation/screens/tag_report_screen.dart';
import 'package:peggy/presentation/widgets/tag_filter_bar.dart';
import 'package:peggy/presentation/widgets/saved_searches_sheet.dart';
import 'package:peggy/presentation/widgets/transaction_card.dart';
import 'package:peggy/presentation/widgets/active_filters_banner.dart';
import 'package:peggy/presentation/widgets/context_aware_empty_state.dart';
import 'package:peggy/domain/services/local_workflow_memory.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/entry_preference_memory.dart';
import 'package:peggy/presentation/screens/local_personalization_screen.dart';

class AdvancedSearchScreen extends StatefulWidget {
  final TransactionSearchFilter? initialFilter;
  final TransactionService? txService;
  final PocketService? pocketService;
  final SavedSearchService? savedSearchService;
  final bool autoInitializeServices;

  const AdvancedSearchScreen({
    super.key,
    this.initialFilter,
    this.txService,
    this.pocketService,
    this.savedSearchService,
    this.autoInitializeServices = true,
  });

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  late final TransactionService _txService;
  late final PocketService _pocketService;
  late final SavedSearchService _savedSearchService;

  late TextEditingController _searchController;
  late TransactionSearchFilter _filter;
  List<Transaction> _results = [];
  Map<int, String> _pocketNames = {};
  Map<int, PocketType> _pocketTypes = {};
  List<String> _allTags = [];
  bool _isLoading = true;
  String? _memoryScope;
  Map<String, String> _aliases = {};
  List<String> _recentQueries = [];
  bool _workflowEnabled = false;

  Future<void> _loadWorkflow() async {
    final scope = SupabaseAuthService().currentUserId;
    final memory = LocalWorkflowMemory(userScope: scope);
    try {
      final enabled = await memory.enabled;
      final aliases = await memory.aliases();
      final recent = await memory.recentSearches();
      if (!mounted || SupabaseAuthService().currentUserId != scope) return;
      setState(() {
        _memoryScope = scope;
        _workflowEnabled = enabled;
        _aliases = aliases;
        _recentQueries = recent;
      });
      _performSearch();
    } on Exception catch (error) {
      debugPrint('Local search memory unavailable: ${error.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Local search memory unavailable; standard search still works.')));
      }
    }
  }

  Future<void> _submitQuery(String query) async {
    _performSearch();
    final scope = SupabaseAuthService().currentUserId;
    if (query.trim().isEmpty) return;
    try {
      await LocalWorkflowMemory(userScope: scope).recordSearch(query);
      if (mounted && SupabaseAuthService().currentUserId == scope) {
        await _loadWorkflow();
      }
    } on Exception catch (error) {
      debugPrint('Local search feedback failed: ${error.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Search completed; local history could not be saved.')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _txService = widget.txService ?? TransactionService();
    _pocketService = widget.pocketService ?? PocketService();
    _savedSearchService = widget.savedSearchService ?? SavedSearchService();

    _filter = widget.initialFilter ?? const TransactionSearchFilter();
    _searchController = TextEditingController(text: _filter.query ?? '');
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      if (widget.autoInitializeServices) {
        await _txService.initialize();
        await _pocketService.initialize();
      }
      _cachePocketNames();
      _performSearch();
      if (widget.autoInitializeServices) await _loadWorkflow();
    } catch (_) {
      // Graceful offline handling
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _cachePocketNames() {
    final pockets = _pocketService.getAll();
    final map = <int, String>{};
    final typeMap = <int, PocketType>{};
    for (final p in pockets) {
      final idInt = int.tryParse(p.id);
      if (idInt != null) {
        map[idInt] = p.name;
        typeMap[idInt] = p.type;
      }
    }
    _pocketNames = map;
    _pocketTypes = typeMap;
    _allTags = _txService.getAllTags();
  }

  void _toggleTag(String tag) {
    final next = {..._filter.tags};
    if (!next.remove(tag)) next.add(tag);
    setState(() {
      _filter = next.isEmpty
          ? _filter.copyWith(clearTags: true)
          : _filter.copyWith(tags: next);
    });
    _performSearch();
  }

  void _openTagReport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TagReportScreen(txService: _txService)),
    );
  }

  void _performSearch() {
    final searchFilter = _filter.copyWith(
      query: _searchController.text.trim().isNotEmpty
          ? _searchController.text.trim()
          : null,
      clearQuery: _searchController.text.trim().isEmpty,
    );

    final alias = SupabaseAuthService().currentUserId == _memoryScope &&
            _workflowEnabled
        ? _aliases[EntryPreferenceMemory.merchantKey(
            _searchController.text.trim())]
        : null;
    final matches = _txService.searchTransactions(
      alias == null ? searchFilter : searchFilter.copyWith(query: alias),
      pocketNames: _pocketNames,
      pocketTypes: _pocketTypes,
    );

    setState(() {
      _filter = searchFilter;
      _results = matches;
    });
  }

  void _onQueryChanged(String query) {
    _performSearch();
  }

  void _openFilterSheet() async {
    TransactionSearchFilter? resetSnapshot;
    final updated = await AdvancedFilterBottomSheet.show(
      context,
      initialFilter: _filter,
      onSaveSearch: (filter) => _promptSaveSearch(filter),
      onReset: (filter) => resetSnapshot = filter,
    );

    if (!mounted) return;

    if (updated != null) {
      setState(() {
        _filter = updated;
      });
      _performSearch();

      final filterToRestore = resetSnapshot;
      if (filterToRestore != null) {
        showUndoSnackBar(
          context: context,
          message: 'Filters reset',
          onUndo: () {
            if (!mounted) return;
            setState(() {
              _filter = filterToRestore;
              _searchController.text = filterToRestore.query ?? '';
            });
            _performSearch();
          },
        );
      }
    }
  }

  void _openSavedSearches() {
    SavedSearchesSheet.show(
      context,
      currentFilter: _filter,
      onSelectSearch: (selectedFilter) {
        setState(() {
          _filter = selectedFilter;
          _searchController.text = selectedFilter.query ?? '';
        });
        _performSearch();
      },
      onSearchSaved: () {
        // Callback on save
      },
    );
  }

  Future<void> _promptSaveSearch(TransactionSearchFilter filterToSave) async {
    final nameController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save This Search'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Save your active search filters for rapid access during reconciliation and audits:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Search Name',
                hintText: 'e.g. Dining Out > 50k, Disputed Cash',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isNotEmpty) {
                Navigator.pop(ctx, nameController.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      await _savedSearchService.saveSearch(name: result, filter: filterToSave);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search "$result" saved!'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _clearAllFilters() {
    final previousFilter = _filter;
    if (!previousFilter.isActive &&
        previousFilter.sortBy == SearchSortOption.dateDesc) {
      return;
    }

    setState(() {
      _filter = const TransactionSearchFilter();
      _searchController.clear();
    });
    _performSearch();
    showUndoSnackBar(
      context: context,
      message: 'Filters reset',
      onUndo: () {
        if (!mounted) return;
        setState(() {
          _filter = previousFilter;
          _searchController.text = previousFilter.query ?? '';
        });
        _performSearch();
      },
    );
  }

  void _applyQuickPreset(String preset) {
    final now = DateTime.now();
    setState(() {
      switch (preset) {
        case 'all':
          _filter = const TransactionSearchFilter();
          _searchController.clear();
          break;
        case 'expenses':
          _filter = _filter.copyWith(type: TransactionType.expense);
          break;
        case 'income':
          _filter = _filter.copyWith(type: TransactionType.income);
          break;
        case 'voided':
          _filter = _filter.copyWith(status: 'voided');
          break;
        case 'this_month':
          _filter = _filter.copyWith(
            startDate: DateTime(now.year, now.month, 1),
            endDate: DateTime(now.year, now.month + 1, 0),
          );
          break;
        case 'large':
          _filter = _filter.copyWith(
            minAmount: 500000,
            sortBy: SearchSortOption.amountDesc,
          );
          break;
      }
    });
    _performSearch();
  }

  Future<void> _exportSearchResults() async {
    if (_results.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No transactions to export')),
      );
      return;
    }

    final pockets = _pocketService.getAll();
    final pocketTypes = <int, PocketType>{
      for (final p in pockets)
        if (int.tryParse(p.id) != null) int.parse(p.id): p.type,
    };

    final csv = CsvFileExport.encode([
      ['ID', 'Date', 'Title', 'Type', 'Category', 'Amount', 'Status',
        'PocketType', 'HasReceipt', 'Institution', 'CorrectionReason', 'Description', 'Tags'],
      for (final tx in _results)
        [
          tx.id,
          tx.date.toIso8601String().split('T').first,
          tx.title,
          tx.type.name,
          tx.category,
          tx.amount,
          tx.status,
          tx.pocketId != null ? (pocketTypes[tx.pocketId]?.name ?? '') : '',
          tx.hasReceipt ? 'Yes' : 'No',
          tx.institution,
          tx.correctionReason,
          tx.description,
          tx.tags.map((tag) => '#$tag').join(' '),
        ],
    ]);
    try {
      final saved = await CsvFileExport.save('peggy_search.csv', csv);
      if (!mounted || !saved) return;
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $error')));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Exported ${_results.length} search results to CSV format!',
        ),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final symbol = themeProvider.currencySymbol;
    final summary = _txService.getSearchSummary(_results);
    final activeCount = _filter.activeFilterCount;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        title: const Text('Advanced Search', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        elevation: 0,
        actions: [
          IconButton(
            key: const ValueKey('tag_report_button'),
            icon: const Icon(Icons.sell_outlined, color: Colors.white),
            tooltip: 'Spending by #Tag',
            onPressed: _openTagReport,
          ),
          IconButton(
            key: const ValueKey('saved_searches_button'),
            icon: const Icon(Icons.bookmarks_outlined, color: Colors.white),
            tooltip: 'Saved Searches & Presets',
            onPressed: _openSavedSearches,
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                key: const ValueKey('open_filter_button'),
                icon: const Icon(Icons.tune, color: Colors.white),
                tooltip: 'Filter Criteria',
                onPressed: _openFilterSheet,
              ),
              if (activeCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryBlue,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '$activeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. Search Bar Box
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: TextField(
                    key: const ValueKey('search_input_field'),
                    controller: _searchController,
                    onChanged: _onQueryChanged,
                    onSubmitted: _submitQuery,
                    decoration: InputDecoration(
                      hintText: 'Search merchant, notes, category...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.primaryNavy),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                _performSearch();
                              },
                            )
                          : IconButton(
                              icon: const Icon(Icons.tune, size: 20),
                              onPressed: _openFilterSheet,
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.cardBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.cardBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.primaryNavy,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_workflowEnabled &&
                    SupabaseAuthService().currentUserId == _memoryScope)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(children: [
                      for (final query in _recentQueries.where((q) =>
                          q.toLowerCase().contains(
                              _searchController.text.trim().toLowerCase())).take(5))
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(query),
                            onPressed: () {
                              _searchController.text = query;
                              _submitQuery(query);
                            },
                          ),
                        ),
                      TextButton(
                        onPressed: () async {
                          await Navigator.push(context, MaterialPageRoute<void>(
                              builder: (_) => const LocalPersonalizationScreen()));
                          if (mounted) _loadWorkflow();
                        },
                        child: const Text('Search aliases'),
                      ),
                    ]),
                  ),
                ActiveFiltersBanner(
                  count: activeCount,
                  onReset: _clearAllFilters,
                ),

                // 2. Quick Preset Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      _buildQuickPresetPill(
                        'All',
                        () => _applyQuickPreset('all'),
                        isSelected: !_filter.isActive,
                      ),
                      _buildQuickPresetPill(
                        'Expenses',
                        () => _applyQuickPreset('expenses'),
                        isSelected: _filter.type == TransactionType.expense,
                      ),
                      _buildQuickPresetPill(
                        'Income',
                        () => _applyQuickPreset('income'),
                        isSelected: _filter.type == TransactionType.income,
                      ),
                      _buildQuickPresetPill(
                        'Voided / Audit',
                        () => _applyQuickPreset('voided'),
                        isSelected: _filter.status == 'voided',
                      ),
                      _buildQuickPresetPill(
                        'This Month',
                        () => _applyQuickPreset('this_month'),
                      ),
                      _buildQuickPresetPill(
                        '> Rp 500k',
                        () => _applyQuickPreset('large'),
                        isSelected: _filter.minAmount == 500000,
                      ),
                    ],
                  ),
                ),

                // 2b. Pocket Type Chip Bar
                PocketTypeFilterBar(
                  selected: _filter.pocketType,
                  onChanged: (type) {
                    setState(() {
                      _filter = type == null
                          ? _filter.copyWith(clearPocketType: true)
                          : _filter.copyWith(pocketType: type);
                    });
                    _performSearch();
                  },
                ),

                // 2c. Hashtag Chip Bar
                TagFilterBar(
                  availableTags: _allTags,
                  selected: _filter.tags,
                  onToggle: _toggleTag,
                  matchMode: _filter.tagMatchMode,
                  onMatchModeChanged: (mode) {
                    setState(() => _filter = _filter.copyWith(tagMatchMode: mode));
                    _performSearch();
                  },
                ),

                // 3. Active Removable Filter Chips (if any)
                if (_filter.isActive)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ..._buildActiveFilterChips(),
                          TextButton(
                            key: const ValueKey('clear_all_filters_button'),
                            onPressed: _clearAllFilters,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: Colors.red.shade400,
                            ),
                            child: const Text(
                              'Clear All',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 4. Financial Summary Bar
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.withOpacity(0.18)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${_results.length} results',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: const BoxDecoration(
                                  color: Colors.grey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Net: $symbol ${PeepMask.fmt(NumberFormat('#,###'), summary.netBalance)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: summary.netBalance >= 0
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                'In: +$symbol ${PeepMask.fmt(NumberFormat('#,###'), summary.totalIncome)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Out: -$symbol ${PeepMask.fmt(NumberFormat('#,###'), summary.totalExpense)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.file_download_outlined,
                              size: 20,
                            ),
                            tooltip: 'Export Results to CSV',
                            onPressed: _exportSearchResults,
                          ),
                          PopupMenuButton<SearchSortOption>(
                            icon: const Icon(Icons.sort, size: 20),
                            tooltip: 'Sort Results',
                            onSelected: (opt) {
                              setState(() {
                                _filter = _filter.copyWith(sortBy: opt);
                              });
                              _performSearch();
                            },
                            itemBuilder: (ctx) =>
                                SearchSortOption.values.map((opt) {
                                  return PopupMenuItem(
                                    value: opt,
                                    child: Row(
                                      children: [
                                        if (_filter.sortBy == opt)
                                          Icon(
                                            Icons.check,
                                            size: 16,
                                            color: theme.primaryColor,
                                          )
                                        else
                                          const SizedBox(width: 16),
                                        const SizedBox(width: 8),
                                        Text(opt.label),
                                      ],
                                    ),
                                  );
                                }).toList(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 5. Results List or Empty State
                Expanded(
                  child: _results.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: _results.length,
                          itemBuilder: (context, index) {
                            final tx = _results[index];
                            return TransactionCard(
                              transaction: tx,
                              onTagTap: _toggleTag,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        TransactionDetailScreen(
                                          transaction: tx,
                                        ),
                                  ),
                                ).then((_) => _loadData());
                              },
                              onDuplicate: () async {
                                await _txService.addTransaction(
                                  tx.copyWith(
                                    id: DateTime.now().millisecondsSinceEpoch
                                        .toString(),
                                    date: DateTime.now(),
                                  ),
                                );
                                _loadData();
                              },
                              onDelete: () async {
                                await _txService.deleteTransaction(tx.id);
                                _loadData();
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: _filter.isActive
          ? FloatingActionButton.extended(
              key: const ValueKey('save_search_fab'),
              onPressed: () => _promptSaveSearch(_filter),
              icon: const Icon(Icons.bookmark_add, color: Colors.white),
              label: const Text(
                'Save Search',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: theme.primaryColor,
            )
          : null,
    );
  }

  Widget _buildQuickPresetPill(
    String label,
    VoidCallback onTap, {
    bool isSelected = false,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: isSelected,
        visualDensity: VisualDensity.compact,
        selectedColor: theme.primaryColor.withOpacity(0.18),
        onSelected: (_) => onTap(),
      ),
    );
  }

  List<Widget> _buildActiveFilterChips() {
    final chips = <Widget>[];

    if (_filter.merchant != null && _filter.merchant!.isNotEmpty) {
      chips.add(
        _buildRemovableChip('Merchant: ${_filter.merchant}', () {
          setState(() => _filter = _filter.copyWith(clearMerchant: true));
          _performSearch();
        }),
      );
    }

    if (_filter.notes != null && _filter.notes!.isNotEmpty) {
      chips.add(
        _buildRemovableChip('Notes: ${_filter.notes}', () {
          setState(() => _filter = _filter.copyWith(clearNotes: true));
          _performSearch();
        }),
      );
    }

    if (_filter.type != null) {
      chips.add(
        _buildRemovableChip('Type: ${_filter.type!.name}', () {
          setState(() => _filter = _filter.copyWith(clearType: true));
          _performSearch();
        }),
      );
    }

    if (_filter.status != null && _filter.status!.isNotEmpty) {
      chips.add(
        _buildRemovableChip('Status: ${_filter.status}', () {
          setState(() => _filter = _filter.copyWith(clearStatus: true));
          _performSearch();
        }),
      );
    }

    if (_filter.minAmount != null || _filter.maxAmount != null) {
      final text = _filter.minAmount != null && _filter.maxAmount != null
          ? 'Rp ${PeepMask.fmt(NumberFormat.compact(), _filter.minAmount)} – ${PeepMask.fmt(NumberFormat.compact(), _filter.maxAmount)}'
          : (_filter.minAmount != null
                ? '> Rp ${PeepMask.fmt(NumberFormat.compact(), _filter.minAmount)}'
                : '< Rp ${PeepMask.fmt(NumberFormat.compact(), _filter.maxAmount)}');
      chips.add(
        _buildRemovableChip(text, () {
          setState(
            () => _filter = _filter.copyWith(
              clearMinAmount: true,
              clearMaxAmount: true,
            ),
          );
          _performSearch();
        }),
      );
    }

    if (_filter.startDate != null || _filter.endDate != null) {
      final text = _filter.startDate != null && _filter.endDate != null
          ? '${DateFormat('MM/dd').format(_filter.startDate!)} – ${DateFormat('MM/dd').format(_filter.endDate!)}'
          : 'From ${DateFormat('MM/dd').format(_filter.startDate!)}';
      chips.add(
        _buildRemovableChip(text, () {
          setState(
            () => _filter = _filter.copyWith(
              clearStartDate: true,
              clearEndDate: true,
            ),
          );
          _performSearch();
        }),
      );
    }

    if (_filter.pocketId != null) {
      final pName =
          _pocketNames[_filter.pocketId] ?? 'Pocket #${_filter.pocketId}';
      chips.add(
        _buildRemovableChip('Pocket: $pName', () {
          setState(() => _filter = _filter.copyWith(clearPocketId: true));
          _performSearch();
        }),
      );
    }

    if (_filter.pocketType != null) {
      chips.add(
        _buildRemovableChip('Pocket Type: ${_filter.pocketType!.name}', () {
          setState(() => _filter = _filter.copyWith(clearPocketType: true));
          _performSearch();
        }),
      );
    }

    if (_filter.tags.isNotEmpty) {
      chips.add(
        _buildRemovableChip(_filter.tags.map((t) => '#$t').join(' '), () {
          setState(() => _filter = _filter.copyWith(clearTags: true));
          _performSearch();
        }),
      );
    }

    if (_filter.categories.isNotEmpty) {
      chips.add(
        _buildRemovableChip('Categories: ${_filter.categories.length}', () {
          setState(() => _filter = _filter.copyWith(clearCategories: true));
          _performSearch();
        }),
      );
    }

    return chips;
  }

  Widget _buildRemovableChip(String label, VoidCallback onRemove) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Chip(
        label: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        backgroundColor: theme.primaryColor.withOpacity(0.1),
        deleteIcon: const Icon(Icons.close, size: 14),
        onDeleted: onRemove,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Widget _buildEmptyState() {
    if (_filter.isActive) {
      return ContextAwareEmptyState.noFilterResults(
        key: const ValueKey('advanced_search_empty_state'),
        activeFilterCount: _filter.activeFilterCount,
        searchQuery: _searchController.text.trim().isNotEmpty
            ? _searchController.text.trim()
            : null,
        primaryButtonKey: const ValueKey('search_clear_active_filters_button'),
        onClearFilters: _clearAllFilters,
      );
    }

    return ContextAwareEmptyState(
      key: const ValueKey('advanced_search_idle_state'),
      icon: Icons.search_rounded,
      iconColor: Colors.blueGrey,
      badgeText: 'Transaction Search',
      badgeColor: Colors.blueGrey,
      title: 'Search Your Transactions',
      subtitle:
          'Search by merchant name, category, pocket, tags, notes, or specific amount ranges.',
      primaryButtonLabel: 'Search All Transactions',
      primaryButtonIcon: Icons.refresh,
      primaryButtonKey: const ValueKey('search_all_tx_button'),
      onPrimaryPressed: _loadData,
    );
  }
}