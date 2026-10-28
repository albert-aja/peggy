import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/saved_search.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/services/saved_search_service.dart';

class SavedSearchesSheet extends StatefulWidget {
  final TransactionSearchFilter currentFilter;
  final Function(TransactionSearchFilter) onSelectSearch;
  final VoidCallback onSearchSaved;

  const SavedSearchesSheet({
    super.key,
    required this.currentFilter,
    required this.onSelectSearch,
    required this.onSearchSaved,
  });

  static Future<void> show(
    BuildContext context, {
    required TransactionSearchFilter currentFilter,
    required Function(TransactionSearchFilter) onSelectSearch,
    required VoidCallback onSearchSaved,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SavedSearchesSheet(
        currentFilter: currentFilter,
        onSelectSearch: (filter) {
          Navigator.of(ctx).pop();
          onSelectSearch(filter);
        },
        onSearchSaved: onSearchSaved,
      ),
    );
  }

  @override
  State<SavedSearchesSheet> createState() => _SavedSearchesSheetState();
}

class _SavedSearchesSheetState extends State<SavedSearchesSheet> {
  final SavedSearchService _service = SavedSearchService();
  List<SavedSearch> _searches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSearches();
  }

  Future<void> _loadSearches() async {
    setState(() => _isLoading = true);
    final list = await _service.getSavedSearches();
    if (mounted) {
      setState(() {
        _searches = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteSearch(SavedSearch search) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Saved Search'),
        content: Text('Are you sure you want to delete "${search.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _service.deleteSearch(search.id);
      _loadSearches();
    }
  }

  Future<void> _promptSaveCurrentSearch() async {
    final nameController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Current Search'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Give your current search criteria a name for quick recall in support & reconciliation:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Search Name',
                hintText: 'e.g. Monthly Grocery Review, Disputed Cash',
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
      await _service.saveSearch(name: result, filter: widget.currentFilter);
      widget.onSearchSaved();
      _loadSearches();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search "$result" saved successfully!'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final presets = _searches.where((s) => s.isPreset).toList();
    final customSearches = _searches.where((s) => !s.isPreset).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.bookmarks, color: theme.primaryColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saved Searches',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'Reconciliation & Audit Presets',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ],
                ),
                if (widget.currentFilter.isActive)
                  ElevatedButton.icon(
                    onPressed: _promptSaveCurrentSearch,
                    icon: const Icon(Icons.bookmark_add, size: 16),
                    label: const Text('Save Current'),
                    style: ElevatedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Content
          Flexible(
            child: _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    children: [
                      if (customSearches.isNotEmpty) ...[
                        _buildSectionTitle('My Saved Searches', Icons.person_outline),
                        const SizedBox(height: 6),
                        ...customSearches.map((s) => _buildSearchCard(s, isCustom: true)),
                        const SizedBox(height: 16),
                      ],

                      _buildSectionTitle('Smart Reconciliation Presets', Icons.auto_awesome),
                      const SizedBox(height: 6),
                      ...presets.map((s) => _buildSearchCard(s, isCustom: false)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchCard(SavedSearch search, {required bool isCustom}) {
    final theme = Theme.of(context);
    final f = search.filter;
    final tags = _buildFilterTags(f);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.withOpacity(0.18)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          _service.markUsed(search.id);
          widget.onSelectSearch(search.filter);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        search.isPreset ? Icons.verified : Icons.bookmark,
                        size: 18,
                        color: search.isPreset ? Colors.blue : theme.primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        search.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                  if (isCustom)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      splashRadius: 18,
                      onPressed: () => _deleteSearch(search),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Preset',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.blue),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Tags summary
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: tags.map((t) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      t,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _buildFilterTags(TransactionSearchFilter f) {
    final tags = <String>[];
    if (f.query != null && f.query!.isNotEmpty) tags.add('Query: "${f.query}"');
    if (f.merchant != null && f.merchant!.isNotEmpty) tags.add('Merchant: ${f.merchant}');
    if (f.notes != null && f.notes!.isNotEmpty) tags.add('Notes: ${f.notes}');
    if (f.type != null) tags.add(f.type!.name.toUpperCase());
    if (f.status != null && f.status!.isNotEmpty) tags.add('Status: ${f.status}');
    if (f.minAmount != null && f.maxAmount != null) {
      tags.add('Rp ${PeepMask.fmt(NumberFormat.compact(), f.minAmount)} – ${PeepMask.fmt(NumberFormat.compact(), f.maxAmount)}');
    } else if (f.minAmount != null) {
      tags.add('> Rp ${PeepMask.fmt(NumberFormat.compact(), f.minAmount)}');
    } else if (f.maxAmount != null) {
      tags.add('< Rp ${PeepMask.fmt(NumberFormat.compact(), f.maxAmount)}');
    }
    if (f.startDate != null || f.endDate != null) {
      if (f.startDate != null && f.endDate != null) {
        tags.add('${DateFormat('MM/dd').format(f.startDate!)} – ${DateFormat('MM/dd').format(f.endDate!)}');
      } else if (f.startDate != null) {
        tags.add('From ${DateFormat('MM/dd').format(f.startDate!)}');
      }
    }
    if (f.categories.isNotEmpty) {
      tags.add('Categories: ${f.categories.join(", ")}');
    }
    if (f.pocketId != null) {
      tags.add('Pocket # ${f.pocketId}');
    }
    return tags.isEmpty ? ['All Transactions'] : tags;
  }
}
