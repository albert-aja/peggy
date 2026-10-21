import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';

class MasterDataRequestsScreen extends StatefulWidget {
  const MasterDataRequestsScreen({super.key});

  @override
  State<MasterDataRequestsScreen> createState() => _MasterDataRequestsScreenState();
}

class _MasterDataRequestsScreenState extends State<MasterDataRequestsScreen> {
  final ApiDataService _apiService = ApiDataService();
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _apiService.getUserMasterDataRequests();
      if (mounted) {
        setState(() {
          _requests = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Data Requests'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRequests,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorView()
              : _requests.isEmpty
                  ? _buildEmptyView()
                  : RefreshIndicator(
                      onRefresh: _loadRequests,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _requests.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, idx) => _buildRequestCard(_requests[idx]),
                      ),
                    ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Failed to load requests',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey600, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadRequests,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.inbox_outlined, size: 48, color: AppColors.grey500),
            ),
            const SizedBox(height: 16),
            const Text(
              'No requests submitted yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'When you request an institution or merchant during pocket or transaction creation, your tickets will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.grey600, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> req) {
    final ticketCode = (req['ticketCode'] ?? req['ticket_code'] ?? 'REQ') as String;
    final category = (req['category'] ?? 'INS') as String;
    final requestedName = (req['requestedName'] ?? req['requested_name'] ?? '') as String;
    final status = (req['status'] ?? 'PENDING') as String;
    final rejectionReason = (req['rejectionReason'] ?? req['rejection_reason']) as String?;
    final createTime = (req['createTime'] ?? req['created_at']) as String?;

    final isInstitution = category == 'INS';

    // Status colors
    final Color statusColor;
    final Color statusBg;
    final String statusLabel;

    switch (status.toUpperCase()) {
      case 'DONE':
        statusColor = const Color(0xFF10B981);
        statusBg = const Color(0xFFD1FAE5);
        statusLabel = 'Approved & Added';
        break;
      case 'REJECTED':
        statusColor = const Color(0xFFEF4444);
        statusBg = const Color(0xFFFEE2E2);
        statusLabel = 'Rejected';
        break;
      case 'PROCESSING':
        statusColor = const Color(0xFF3B82F6);
        statusBg = const Color(0xFFDBEAFE);
        statusLabel = 'Processing';
        break;
      case 'PENDING':
      default:
        statusColor = const Color(0xFFF59E0B);
        statusBg = const Color(0xFFFEF3C7);
        statusLabel = 'Under Review';
        break;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.grey200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Category icon + Ticket Code + Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isInstitution
                            ? const Color(0xFFEFF6FF)
                            : const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isInstitution ? Icons.account_balance : Icons.storefront,
                        size: 18,
                        color: isInstitution
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF9333EA),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ticketCode,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBg,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Requested Name
            Text(
              requestedName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),

            // Subtitle
            Text(
              isInstitution
                  ? 'Financial Institution Request'
                  : 'Merchant Master Data Request',
              style: const TextStyle(color: AppColors.grey600, fontSize: 12),
            ),

            if (createTime != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 14, color: AppColors.grey500),
                  const SizedBox(width: 4),
                  Text(
                    'Submitted: ${_formatDate(createTime)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.grey500),
                  ),
                ],
              ),
            ],

            // Rejection reason banner
            if (status.toUpperCase() == 'REJECTED' && rejectionReason != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, size: 14, color: Color(0xFFDC2626)),
                        SizedBox(width: 4),
                        Text(
                          'Review Feedback:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rejectionReason,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                    ),
                  ],
                ),
              ),
            ],

            // Institution pocket intent indicator
            if (isInstitution) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: status.toUpperCase() == 'DONE'
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: status.toUpperCase() == 'DONE'
                        ? const Color(0xFFBBF7D0)
                        : AppColors.grey200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      status.toUpperCase() == 'DONE'
                          ? Icons.check_circle_outline
                          : Icons.hourglass_top,
                      size: 16,
                      color: status.toUpperCase() == 'DONE'
                          ? const Color(0xFF16A34A)
                          : AppColors.grey600,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status.toUpperCase() == 'DONE'
                            ? 'Institution approved! Your pocket has been created automatically.'
                            : status.toUpperCase() == 'REJECTED'
                                ? 'Institution rejected. Pending pocket creation was cancelled.'
                                : 'Pocket creation will resume automatically once approved.',
                        style: TextStyle(
                          fontSize: 12,
                          color: status.toUpperCase() == 'DONE'
                              ? const Color(0xFF15803D)
                              : AppColors.grey700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
