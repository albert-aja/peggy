import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/data_quality_issue.dart';
import 'package:peggy/domain/services/data_quality_service.dart';
import 'package:peggy/presentation/screens/data_quality_detail_screen.dart';

class DataQualityScreen extends StatefulWidget {
  const DataQualityScreen({super.key});

  @override
  State<DataQualityScreen> createState() => _DataQualityScreenState();
}

class _DataQualityScreenState extends State<DataQualityScreen> {
  final DataQualityService _service = DataQualityService();

  bool _isLoading = true;
  bool _isChecking = false;
  DataQualitySummary _summary = const DataQualitySummary();
  List<DataQualityIssue> _issues = [];

  String _filterCategory = 'ALL';
  String _statusFilter = 'ALL';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final summaryFuture = _service.fetchSummary();
    final issuesFuture = _service.fetchIssues(
      status: _statusFilter,
      query: _searchQuery,
    );

    final results = await Future.wait([summaryFuture, issuesFuture]);
    if (mounted) {
      setState(() {
        _summary = results[0] as DataQualitySummary;
        _issues = results[1] as List<DataQualityIssue>;
        _isLoading = false;
      });
    }
  }

  Future<void> _triggerAudit() async {
    setState(() => _isChecking = true);
    final success = await _service.runCheck('ALL');
    if (mounted) {
      setState(() => _isChecking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Deterministic quality audit completed successfully.'
                : 'Failed to run audit check.',
          ),
          backgroundColor: success ? Colors.green.shade800 : Colors.red.shade800,
        ),
      );
      _loadData();
    }
  }

  List<DataQualityIssue> get _filteredIssues {
    return _issues.filter((issue) {
      if (_filterCategory == 'DUPLICATES') {
        if (!issue.issueCode.contains('DUPLICATE')) return false;
      } else if (_filterCategory == 'CATEGORIES') {
        if (!issue.issueCode.contains('CATEGORY')) return false;
      } else if (_filterCategory == 'BALANCE') {
        if (!issue.issueCode.contains('BALANCE')) return false;
      } else if (_filterCategory == 'ACTIONABLE') {
        if (issue.status != DataQualityStatus.open) return false;
      }

      if (_searchQuery.trim().isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesTitle = issue.title.toLowerCase().contains(query);
        final matchesDesc = issue.description.toLowerCase().contains(query);
        final matchesCode = issue.issueCode.toLowerCase().contains(query);
        return matchesTitle || matchesDesc || matchesCode;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM, HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Data Quality'),
        actions: [
          IconButton(
            icon: _isChecking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed: (_isLoading || _isChecking) ? null : _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // KPI Summary Banner
            _buildSummaryBanner(dateFormat),

            const SizedBox(height: 16),

            // Diagnostic Trigger Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, color: AppColors.darkBg, size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'On-Demand Quality Audit',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          'Verifies duplicate purchases, balance math & categories',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _isChecking ? null : _triggerAudit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.darkBg,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isChecking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.darkBg),
                          )
                        : const Text('Run Check', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Search Bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search findings by title, pocket, or code...',
                hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                          _loadData();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val);
              },
            ),

            const SizedBox(height: 12),

            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('ALL', 'All Items'),
                  const SizedBox(width: 8),
                  _buildFilterChip('ACTIONABLE', 'Actionable (${_summary.openCount})'),
                  const SizedBox(width: 8),
                  _buildFilterChip('DUPLICATES', 'Duplicates'),
                  const SizedBox(width: 8),
                  _buildFilterChip('CATEGORIES', 'Categories'),
                  const SizedBox(width: 8),
                  _buildFilterChip('BALANCE', 'Balances'),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Issues Feed
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_filteredIssues.isEmpty)
              _buildEmptyState()
            else
              ..._filteredIssues.map((issue) => _buildIssueCard(issue, dateFormat)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryBanner(DateFormat dateFormat) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined, color: AppColors.accent, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Financial Data Reliability',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              if (_summary.lastCheckTime != null)
                Text(
                  'Audited: ${dateFormat.format(_summary.lastCheckTime!)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetricPill('Open Items', '${_summary.openCount}', Colors.amberAccent),
              _buildMetricPill('Critical', '${_summary.criticalCount}', Colors.redAccent),
              _buildMetricPill('High Priority', '${_summary.highCount}', Colors.orangeAccent),
              _buildMetricPill('Resolved', '${_summary.resolvedCount}', Colors.greenAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricPill(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _filterCategory == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : Colors.black87,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.darkBg,
      backgroundColor: Colors.grey.shade100,
      onSelected: (selected) {
        if (selected) {
          setState(() => _filterCategory = key);
        }
      },
    );
  }

  Widget _buildIssueCard(DataQualityIssue issue, DateFormat dateFormat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: issue.isOpen ? issue.severityColor.withOpacity(0.4) : Colors.grey.shade200,
          width: issue.isOpen ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DataQualityDetailScreen(
                  issueId: issue.id,
                  initialIssue: issue,
                ),
              ),
            );
            _loadData();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(issue.severityIcon, size: 16, color: issue.severityColor),
                    const SizedBox(width: 6),
                    Text(
                      issue.humanSeverityTitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: issue.severityColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: issue.statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        issue.status.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: issue.statusColor,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      dateFormat.format(issue.lastDetectedAt),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  issue.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkBg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  issue.description,
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                // Advice snippet
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.tips_and_updates_outlined, size: 14, color: Colors.amber.shade800),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          issue.humanAdvice,
                          style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (issue.resourceType != null)
                      Text(
                        'Ref: ${issue.resourceType} #${issue.resourceId ?? ''}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey, fontFamily: 'monospace'),
                      )
                    else
                      const SizedBox(),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Investigate', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBg)),
                        SizedBox(width: 2),
                        Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.darkBg),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle_outline, size: 48, color: Colors.green.shade700),
          ),
          const SizedBox(height: 16),
          const Text(
            'Financial Records Healthy',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.darkBg,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'No duplicate transactions, balance discrepancies, or missing categories were found for your account.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

extension IterableExtension<T> on Iterable<T> {
  Iterable<T> filter(bool Function(T element) test) => where(test);
}
