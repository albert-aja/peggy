import 'dart:async';
import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/domain/services/contact_service.dart';

/// Interactive modal bottom sheet for searching, selecting, and assigning roles to pocket invitees.
class InvitePickerBottomSheet extends StatefulWidget {
  final List<InviteCandidate> initialSelected;
  final String? pocketId;

  const InvitePickerBottomSheet({
    super.key,
    this.initialSelected = const [],
    this.pocketId,
  });

  static Future<List<InviteCandidate>?> show(
    BuildContext context, {
    List<InviteCandidate> initialSelected = const [],
    String? pocketId,
  }) {
    return showModalBottomSheet<List<InviteCandidate>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InvitePickerBottomSheet(
        initialSelected: initialSelected,
        pocketId: pocketId,
      ),
    );
  }

  @override
  State<InvitePickerBottomSheet> createState() => _InvitePickerBottomSheetState();
}

class _InvitePickerBottomSheetState extends State<InvitePickerBottomSheet> {
  final ContactService _contactService = ContactService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _manualInputController = TextEditingController();

  List<InviteCandidate> _candidates = [];
  final Map<int, InviteCandidate> _selected = {};
  bool _isLoading = true;
  String? _error;
  Timer? _debounce;
  String _filter = 'all'; // 'all', 'contacts', 'recent'
  String _manualRole = 'member';
  bool _isManualInputExpanded = false;

  final List<String> _availableRoles = ['member', 'viewer', 'editor', 'admin'];

  @override
  void initState() {
    super.initState();
    for (final item in widget.initialSelected) {
      _selected[item.userId] = item.copyWith();
    }
    _loadCandidates();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _manualInputController.dispose();
    super.dispose();
  }

  Future<void> _loadCandidates([String? query]) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _contactService.getInviteCandidates(
        query: query,
        pocketId: widget.pocketId,
        limit: 50,
      );
      if (mounted) {
        setState(() {
          _candidates = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _loadCandidates(val.trim());
    });
  }

  void _toggleCandidate(InviteCandidate candidate) {
    setState(() {
      if (_selected.containsKey(candidate.userId)) {
        _selected.remove(candidate.userId);
      } else {
        _selected[candidate.userId] = candidate.copyWith();
      }
    });
  }

  void _updateRole(int userId, String role) {
    setState(() {
      if (_selected.containsKey(userId)) {
        _selected[userId]!.selectedRole = role;
      }
      final idx = _candidates.indexWhere((c) => c.userId == userId);
      if (idx >= 0) {
        _candidates[idx].selectedRole = role;
      }
    });
  }

  void _addManualCandidate() {
    final text = _manualInputController.text.trim();
    if (text.isEmpty) return;

    int? parsedId;
    if (text.toUpperCase().startsWith('US-') || text.toUpperCase().startsWith('USER-')) {
      final digits = text.substring(text.indexOf('-') + 1);
      parsedId = int.tryParse(digits);
    } else {
      parsedId = int.tryParse(text);
    }

    // Generate simulated user ID if input is email or username
    final userId = parsedId ?? text.hashCode.abs();
    final displayName = text.contains('@') ? text.split('@')[0] : text;
    final userCode = parsedId != null ? 'US-$parsedId' : 'US-$userId';

    final manual = InviteCandidate(
      userId: userId,
      displayName: displayName,
      userCode: userCode,
      email: text.contains('@') ? text : null,
      isContact: false,
      selectedRole: _manualRole,
    );

    setState(() {
      _selected[userId] = manual;
      if (!_candidates.any((c) => c.userId == userId)) {
        _candidates.insert(0, manual);
      }
      _manualInputController.clear();
      _isManualInputExpanded = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added $displayName as $_manualRole')),
    );
  }

  List<InviteCandidate> get _filteredCandidates {
    if (_filter == 'contacts') {
      return _candidates.where((c) => c.isContact).toList();
    } else if (_filter == 'recent') {
      return _candidates.where((c) => c.interactionCount > 0).toList();
    }
    return _candidates;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Invite Members',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkBg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selected.isEmpty
                          ? 'Select contacts or recent users'
                          : '${_selected.length} member${_selected.length > 1 ? 's' : ''} selected',
                      style: TextStyle(
                        fontSize: 13,
                        color: _selected.isNotEmpty ? AppColors.darkBg : AppColors.grey600,
                        fontWeight: _selected.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.grey700),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.grey300),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search by name, code (US-100), or email...',
                  hintStyle: const TextStyle(color: AppColors.grey500, fontSize: 14),
                  prefixIcon: const Icon(Icons.search, color: AppColors.darkBg, size: 22),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _loadCandidates();
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),

          // Filter Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                _buildFilterChip('All', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Contacts', 'contacts'),
                const SizedBox(width: 8),
                _buildFilterChip('Recent', 'recent'),
              ],
            ),
          ),

          const Divider(height: 16),

          // Candidate List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.darkBg),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, color: AppColors.expenseRed, size: 40),
                            const SizedBox(height: 8),
                            Text('Failed to load suggestions', style: TextStyle(color: AppColors.grey700)),
                            TextButton(
                              onPressed: () => _loadCandidates(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredCandidates.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            itemCount: _filteredCandidates.length,
                            separatorBuilder: (ctx, i) => const Divider(height: 1, indent: 68),
                            itemBuilder: (ctx, i) {
                              final item = _filteredCandidates[i];
                              final isChecked = _selected.containsKey(item.userId);
                              final currentRole = _selected[item.userId]?.selectedRole ?? item.selectedRole;
                              return _buildCandidateTile(item, isChecked, currentRole);
                            },
                          ),
          ),

          // Manual Entry Expandable Bar
          _buildManualEntrySection(),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pop(context, _selected.values.toList());
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_add_alt_1, color: AppColors.accent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        _selected.isEmpty
                            ? 'Continue Without Invitees'
                            : 'Add ${_selected.length} Invitee${_selected.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.darkBg : AppColors.grey100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.darkBg : AppColors.grey300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppColors.white : AppColors.grey700,
          ),
        ),
      ),
    );
  }

  Widget _buildCandidateTile(InviteCandidate item, bool isChecked, String currentRole) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: isChecked ? AppColors.darkBg : AppColors.grey200,
            child: Text(
              item.displayName.isNotEmpty ? item.displayName[0].toUpperCase() : '?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isChecked ? AppColors.accent : AppColors.darkBg,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // User Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: AppColors.black,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (item.isContact)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.incomeGreen.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Contact',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.incomeGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      item.userCode,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.grey600,
                        fontFamily: 'monospace',
                      ),
                    ),
                    if (item.email != null) ...[
                      const Text(' • ', style: TextStyle(color: AppColors.grey500)),
                      Flexible(
                        child: Text(
                          item.email!,
                          style: const TextStyle(fontSize: 12, color: AppColors.grey600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Role Dropdown (active when selected)
          if (isChecked)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.grey300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: currentRole,
                  isDense: true,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkBg,
                  ),
                  items: _availableRoles.map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(role[0].toUpperCase() + role.substring(1)),
                    );
                  }).toList(),
                  onChanged: (newRole) {
                    if (newRole != null) {
                      _updateRole(item.userId, newRole);
                    }
                  },
                ),
              ),
            ),

          // Select Checkbox
          Checkbox(
            value: isChecked,
            activeColor: AppColors.darkBg,
            checkColor: AppColors.accent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            onChanged: (_) => _toggleCandidate(item),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search_outlined, size: 48, color: AppColors.grey500),
          const SizedBox(height: 12),
          const Text(
            'No matching candidates found',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.grey700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Use the "Enter User Code / Email" option below\nto invite anyone directly.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildManualEntrySection() {
    return Material(
      color: AppColors.grey50,
      shape: const Border(top: BorderSide(color: AppColors.grey200)),
      child: ExpansionTile(
        initiallyExpanded: _isManualInputExpanded,
        onExpansionChanged: (v) => setState(() => _isManualInputExpanded = v),
        leading: const Icon(Icons.person_add_alt, color: AppColors.darkBg, size: 20),
        title: const Text(
          'Invite by User Code or Email',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.darkBg,
          ),
        ),
        trailing: Icon(
          _isManualInputExpanded ? Icons.expand_less : Icons.expand_more,
          color: AppColors.darkBg,
        ),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualInputController,
                  decoration: InputDecoration(
                    hintText: 'e.g. US-101 or user@email.com',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _manualRole,
                isDense: true,
                items: _availableRoles.map((r) {
                  return DropdownMenuItem(
                    value: r,
                    child: Text(r[0].toUpperCase() + r.substring(1), style: const TextStyle(fontSize: 12)),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _manualRole = v!),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.darkBg,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _addManualCandidate,
                child: const Text('Add', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
