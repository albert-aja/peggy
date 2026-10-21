import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/contact_model.dart';
import 'package:peggy/domain/services/contact_service.dart';

/// Screen allowing users to manage friends and contacts, accept/reject pending requests,
/// cancel outgoing invitations, and manage blocked users.
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> with SingleTickerProviderStateMixin {
  final ContactService _contactService = ContactService();
  late TabController _tabController;

  List<ContactModel> _allContacts = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _contactService.getContacts();
      if (mounted) {
        setState(() {
          _allContacts = list;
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

  List<ContactModel> get _acceptedContacts {
    return _allContacts.where((c) {
      final matchesStatus = c.status == 'accepted';
      if (!matchesStatus) return false;
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.displayName.toLowerCase().contains(q) ||
          c.userCode.toLowerCase().contains(q) ||
          (c.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  List<ContactModel> get _incomingRequests {
    return _allContacts.where((c) => c.status == 'pending' && !c.isRequester).toList();
  }

  List<ContactModel> get _outgoingRequests {
    return _allContacts.where((c) => c.status == 'pending' && c.isRequester).toList();
  }

  List<ContactModel> get _blockedUsers {
    return _allContacts.where((c) => c.status == 'blocked').toList();
  }

  Future<void> _showAddContactDialog() async {
    final controller = TextEditingController();
    bool isSubmitting = false;
    String? dialogError;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.person_add_alt_1, color: AppColors.darkBg),
              SizedBox(width: 8),
              Text('Add Contact', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your friend\'s User Code (e.g. US-1002) or registered email address to send a contact request.',
                style: TextStyle(fontSize: 13, color: AppColors.grey600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'User Code or Email',
                  hintText: 'e.g. US-1002 or name@example.com',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  errorText: dialogError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final input = controller.text.trim();
                      if (input.isEmpty) {
                        setDialogState(() => dialogError = 'Please enter a code or email');
                        return;
                      }
                      setDialogState(() {
                        isSubmitting = true;
                        dialogError = null;
                      });

                      try {
                        await _contactService.sendContactRequest(identifier: input);
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Contact request sent successfully!'),
                              backgroundColor: AppColors.incomeGreen,
                            ),
                          );
                          _loadData();
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSubmitting = false;
                          dialogError = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Send Request'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptRequest(ContactModel contact) async {
    try {
      await _contactService.acceptContactRequest(contact.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Accepted ${contact.displayName}\'s request!')),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to accept: $e'), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  Future<void> _rejectRequest(ContactModel contact) async {
    try {
      await _contactService.rejectContactRequest(contact.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Declined ${contact.displayName}\'s request.')),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to decline: $e'), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  Future<void> _cancelRequest(ContactModel contact) async {
    try {
      await _contactService.cancelContactRequest(contact.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cancelled request to ${contact.displayName}.')),
      );
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to cancel: $e'), backgroundColor: AppColors.expenseRed),
      );
    }
  }

  Future<void> _removeContact(ContactModel contact) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Contact?'),
        content: Text('Are you sure you want to remove ${contact.displayName} from your contacts?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expenseRed),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _contactService.removeContact(contact.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Removed ${contact.displayName} from contacts.')),
          );
          _loadData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to remove: $e'), backgroundColor: AppColors.expenseRed),
          );
        }
      }
    }
  }

  Future<void> _blockUser(ContactModel contact) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Block User?'),
        content: Text(
          'Blocking ${contact.displayName} will prevent them from sending invitations, friend requests, or viewing your profile.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expenseRed),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _contactService.blockUser(contact.contactUserId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Blocked ${contact.displayName}.')),
          );
          _loadData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to block: $e'), backgroundColor: AppColors.expenseRed),
          );
        }
      }
    }
  }

  Future<void> _unblockUser(ContactModel contact) async {
    try {
      await _contactService.unblockUser(contact.contactUserId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unblocked ${contact.displayName}.')),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to unblock: $e'), backgroundColor: AppColors.expenseRed),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _incomingRequests.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts & Friends'),
        actions: [
          IconButton(
            tooltip: 'Add Contact',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: _showAddContactDialog,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Contacts (${_acceptedContacts.length})'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Requests'),
                  if (pendingCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$pendingCount',
                        style: const TextStyle(
                          color: AppColors.darkBg,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(text: 'Blocked (${_blockedUsers.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: AppColors.expenseRed),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildContactsTab(),
                    _buildRequestsTab(),
                    _buildBlockedTab(),
                  ],
                ),
    );
  }

  Widget _buildContactsTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search contacts by name, code, email...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              ),
            ),
          ),
          Expanded(
            child: _acceptedContacts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isNotEmpty ? 'No contacts match "$_searchQuery"' : 'No contacts yet',
                          style: TextStyle(color: Colors.grey[600], fontSize: 16),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _showAddContactDialog,
                          icon: const Icon(Icons.person_add_alt_1, size: 18),
                          label: const Text('Add a Contact'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _acceptedContacts.length,
                    itemBuilder: (ctx, index) {
                      final contact = _acceptedContacts[index];
                      return _buildContactTile(contact);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(ContactModel contact) {
    final initials = contact.displayName.isNotEmpty
        ? contact.displayName.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase()
        : '?';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.darkBg.withValues(alpha: 0.12),
          child: Text(
            initials,
            style: const TextStyle(
              color: AppColors.darkBg,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                contact.displayName,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.grey200,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                contact.userCode,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.grey700),
              ),
            ),
          ],
        ),
        subtitle: contact.email != null
            ? Text(
                contact.email!,
                style: const TextStyle(fontSize: 12, color: AppColors.grey600),
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, size: 20),
          onSelected: (val) {
            if (val == 'remove') _removeContact(contact);
            if (val == 'block') _blockUser(contact);
          },
          itemBuilder: (ctx) => [
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.person_remove_outlined, size: 18, color: AppColors.expenseRed),
                  SizedBox(width: 8),
                  Text('Remove Contact', style: TextStyle(color: AppColors.expenseRed)),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'block',
              child: Row(
                children: [
                  Icon(Icons.block, size: 18, color: AppColors.expenseRed),
                  SizedBox(width: 8),
                  Text('Block User', style: TextStyle(color: AppColors.expenseRed)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsTab() {
    final incoming = _incomingRequests;
    final outgoing = _outgoingRequests;

    if (incoming.isEmpty && outgoing.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mail_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text('No pending contact requests', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (incoming.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.call_received, size: 18, color: AppColors.darkBg),
                  const SizedBox(width: 8),
                  Text(
                    'Incoming Requests (${incoming.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
            ),
            ...incoming.map((req) => _buildIncomingRequestCard(req)),
            const SizedBox(height: 16),
          ],
          if (outgoing.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.call_made, size: 18, color: AppColors.grey600),
                  const SizedBox(width: 8),
                  Text(
                    'Sent Requests (${outgoing.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
            ),
            ...outgoing.map((req) => _buildOutgoingRequestCard(req)),
          ],
        ],
      ),
    );
  }

  Widget _buildIncomingRequestCard(ContactModel req) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.accent.withValues(alpha: 0.25),
              child: Text(
                req.displayName.isNotEmpty ? req.displayName[0].toUpperCase() : '?',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.darkBg),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    req.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    req.userCode,
                    style: const TextStyle(fontSize: 12, color: AppColors.grey600),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Decline',
              icon: const Icon(Icons.close, color: AppColors.expenseRed, size: 20),
              onPressed: () => _rejectRequest(req),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.darkBg,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => _acceptRequest(req),
              child: const Text('Accept', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutgoingRequestCard(ContactModel req) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.grey200,
              child: Text(
                req.displayName.isNotEmpty ? req.displayName[0].toUpperCase() : '?',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.grey700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    req.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${req.userCode} • Pending',
                    style: const TextStyle(fontSize: 12, color: AppColors.grey600),
                  ),
                ],
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                side: const BorderSide(color: AppColors.grey300),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => _cancelRequest(req),
              child: const Text('Cancel', style: TextStyle(fontSize: 12, color: AppColors.grey600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedTab() {
    final blocked = _blockedUsers;

    if (blocked.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text('No blocked users', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: blocked.length,
        itemBuilder: (ctx, index) {
          final user = blocked[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.grey200,
                child: Icon(Icons.block, size: 18, color: AppColors.grey600),
              ),
              title: Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(user.userCode, style: const TextStyle(fontSize: 12)),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.grey200,
                  foregroundColor: AppColors.darkBg,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => _unblockUser(user),
                child: const Text('Unblock', style: TextStyle(fontSize: 12)),
              ),
            ),
          );
        },
      ),
    );
  }
}
