import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:intl/intl.dart';
import 'package:peggy/presentation/screens/subpocket_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/invite_candidate.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/models/pocket_allocation_summary.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/screens/contacts_screen.dart';
import 'package:peggy/presentation/widgets/invite_picker_bottom_sheet.dart';
import 'package:peggy/presentation/widgets/institution_badge.dart';
import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/presentation/screens/master_data_requests_screen.dart';
import 'package:peggy/presentation/screens/shared_wallet_hub_screen.dart';
import 'package:peggy/presentation/screens/balance_reconciliation_screen.dart';
import 'package:peggy/presentation/screens/estatement_import_screen.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';
import 'package:peggy/presentation/screens/historical_balance_screen.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/step_up_auth_service.dart';
import 'package:peggy/presentation/widgets/orphan_reclaimer_sheet.dart';
import 'package:peggy/presentation/widgets/context_aware_empty_state.dart';

class PocketScreen extends StatefulWidget {
  const PocketScreen({super.key});

  @override
  State<PocketScreen> createState() => _PocketScreenState();
}

class _PocketScreenState extends State<PocketScreen> {
  final PocketService _service = PocketService();
  final GoalService _goalService = GoalService();
  bool _isLoading = false;
  String? _error;
  PocketType? _selectedTypeFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await _service.refresh();
      await _goalService.initialize();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showPocketDialog({Pocket? existing}) {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final balanceController = TextEditingController(text: existing != null ? existing.balance.toStringAsFixed(0) : '0');
    PocketType selectedType = existing?.type ?? PocketType.cash;
    String selectedCurrency = existing?.currency ?? 'IDR';
    String selectedInstitution = existing?.institutionId ??
        (selectedType == PocketType.bank ? 'Bank Central Asia (BCA)' : 'GoPay');
    bool isShared = false;
    List<InviteCandidate> selectedInvitees = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(existing == null ? l10n.addPocket : l10n.editPocket),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.pocketName,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<PocketType>(
                  value: selectedType,
                  decoration: InputDecoration(
                    labelText: l10n.type,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: PocketType.cash,
                      child: Row(children: [
                        const Icon(Icons.wallet, size: 18),
                        const SizedBox(width: 8),
                        Text(l10n.pocketTypeCash),
                      ]),
                    ),
                    DropdownMenuItem(
                      value: PocketType.bank,
                      child: Row(children: [
                        const Icon(Icons.account_balance, size: 18),
                        const SizedBox(width: 8),
                        Text(l10n.pocketTypeBank),
                      ]),
                    ),
                    DropdownMenuItem(
                      value: PocketType.ewallet,
                      child: Row(children: [
                        const Icon(Icons.phone_android, size: 18),
                        const SizedBox(width: 8),
                        Text(l10n.pocketTypeEwallet),
                      ]),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => selectedType = v!),
                ),
                if (selectedType == PocketType.bank || selectedType == PocketType.ewallet) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedInstitution,
                    decoration: InputDecoration(
                      labelText: selectedType == PocketType.bank ? 'Bank Institution' : 'E-Wallet Provider',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      prefixIcon: Icon(selectedType == PocketType.bank ? Icons.account_balance : Icons.phone_android, size: 20),
                    ),
                    items: (selectedType == PocketType.bank
                            ? [
                                'Bank Central Asia (BCA)',
                                'Bank Mandiri',
                                'Bank Rakyat Indonesia (BRI)',
                                'Bank Negara Indonesia (BNI)',
                                'Bank Syariah Indonesia (BSI)',
                                'Bank Jago',
                                'CIMB Niaga',
                                'Permata Bank',
                                'Other',
                              ]
                            : ['GoPay', 'OVO', 'DANA', 'ShopeePay', 'LinkAja', 'Other'])
                        .map((inst) => DropdownMenuItem(
                              value: inst,
                              child: Row(
                                children: [
                                  InstitutionBadge(institutionName: inst, size: 20),
                                  const SizedBox(width: 8),
                                  Text(inst),
                                ],
                              ),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedInstitution = v);
                    },
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                      icon: const Icon(Icons.add_circle_outline, size: 15),
                      label: const Text("Can't find your institution? Request it", style: TextStyle(fontSize: 12)),
                      onPressed: () {
                        _showRequestInstitutionDialog(
                          pocketName: nameController.text.trim(),
                          pocketType: selectedType,
                          pocketCurrency: selectedCurrency,
                          invitees: isShared && selectedInvitees.isNotEmpty
                              ? selectedInvitees.map((c) => {'userId': c.userId, 'role': c.selectedRole}).toList()
                              : null,
                          onSubmitted: (ticketCode) {
                            Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Institution request $ticketCode submitted! Pocket will be created once approved.'),
                                  action: SnackBarAction(
                                    label: 'View',
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const MasterDataRequestsScreen()),
                                      );
                                    },
                                  ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCurrency,
                  decoration: InputDecoration(
                    labelText: l10n.currencyLabel,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'IDR', child: Text('IDR — Indonesian Rupiah')),
                    DropdownMenuItem(value: 'USD', child: Text('USD — US Dollar')),
                    DropdownMenuItem(value: 'SGD', child: Text('SGD — Singapore Dollar')),
                    DropdownMenuItem(value: 'MYR', child: Text('MYR — Malaysian Ringgit')),
                    DropdownMenuItem(value: 'EUR', child: Text('EUR — Euro')),
                    DropdownMenuItem(value: 'JPY', child: Text('JPY — Japanese Yen')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedCurrency = v!),
                ),
                if (existing == null) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: balanceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Initial Balance',
                      prefixText: '$selectedCurrency ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Shared Pocket',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Invite friends or contacts to manage funds together',
                      style: TextStyle(fontSize: 12, color: AppColors.grey600),
                    ),
                    value: isShared,
                    activeColor: AppColors.darkBg,
                    onChanged: (val) {
                      setDialogState(() => isShared = val);
                    },
                  ),
                  if (isShared) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Members (${selectedInvitees.length})',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final result = await InvitePickerBottomSheet.show(
                              context,
                              initialSelected: selectedInvitees,
                            );
                            if (result != null) {
                              setDialogState(() {
                                selectedInvitees = result;
                              });
                            }
                          },
                          icon: const Icon(Icons.person_add_alt_1, size: 16),
                          label: Text(selectedInvitees.isEmpty ? 'Select Friends' : 'Edit Invitees'),
                        ),
                      ],
                    ),
                    if (selectedInvitees.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.grey50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.grey200),
                        ),
                        child: const Center(
                          child: Text(
                            'No members selected yet.\nTap "Select Friends" to pick contacts or search by User Code.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppColors.grey600),
                          ),
                        ),
                      )
                    else
                      Container(
                        constraints: const BoxConstraints(maxHeight: 160),
                        decoration: BoxDecoration(
                          color: AppColors.grey50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.grey200),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: selectedInvitees.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, idx) {
                            final invitee = selectedInvitees[idx];
                            return ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                              leading: CircleAvatar(
                                radius: 14,
                                backgroundColor: AppColors.darkBg.withValues(alpha: 0.12),
                                child: Text(
                                  invitee.displayName.isNotEmpty
                                      ? invitee.displayName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBg),
                                ),
                              ),
                              title: Text(
                                invitee.displayName,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${invitee.userCode} • ${invitee.selectedRole.toUpperCase()}',
                                style: const TextStyle(fontSize: 10, color: AppColors.grey600),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.close, size: 16, color: AppColors.grey500),
                                onPressed: () {
                                  setDialogState(() {
                                    selectedInvitees.removeAt(idx);
                                  });
                                },
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                try {
                  final initialBal = double.tryParse(balanceController.text.trim()) ?? 0.0;
                  final instId = (selectedType == PocketType.bank || selectedType == PocketType.ewallet)
                      ? selectedInstitution
                      : null;
                  if (existing == null) {
                    await _service.createPocket(
                      name: nameController.text.trim(),
                      type: selectedType,
                      currency: selectedCurrency,
                      initialBalance: initialBal,
                      institutionId: instId,
                      invitees: isShared && selectedInvitees.isNotEmpty
                          ? selectedInvitees
                              .map((c) => PocketInviteeInput(userId: c.userId, role: c.selectedRole))
                              .toList()
                          : null,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isShared && selectedInvitees.isNotEmpty
                                ? 'Shared pocket created with ${selectedInvitees.length} invitee(s)!'
                                : l10n.pocketAdded,
                          ),
                        ),
                      );
                    }
                  } else {
                    await _service.updatePocket(
                      existing.copyWith(
                        name: nameController.text.trim(),
                        type: selectedType,
                        currency: selectedCurrency,
                        institutionId: instId,
                      ),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.pocketUpdated)),
                      );
                    }
                  }
                  if (mounted) setState(() {});
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deletePocket(Pocket pocket) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmDeleteTitle),
        content: Text(l10n.confirmDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      try {
        await _service.deletePocket(pocket.id);
        setState(() {});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.pocketDeleted)),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  void _showRequestInstitutionDialog({
    required String pocketName,
    required PocketType pocketType,
    required String pocketCurrency,
    List<Map<String, dynamic>>? invitees,
    required ValueChanged<String> onSubmitted,
  }) {
    final reqNameController = TextEditingController();
    String reqType = pocketType == PocketType.ewallet ? 'ewallet' : 'bank';
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (reqCtx) => StatefulBuilder(
        builder: (reqCtx, setReqState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.add_business, size: 22, color: Color(0xFF2563EB)),
              SizedBox(width: 8),
              Text('Request Institution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cannot find your bank or e-wallet? Submit a request to add it. Your pocket configuration will be saved and created automatically once approved.',
                  style: TextStyle(fontSize: 12, color: AppColors.grey600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reqNameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Institution Name *',
                    hintText: 'e.g. SeaBank, Allo Bank, Line Bank',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: reqType,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'bank', child: Text('Bank')),
                    DropdownMenuItem(value: 'ewallet', child: Text('E-Wallet')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) => setReqState(() => reqType = v!),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bookmark_added, size: 18, color: Color(0xFF16A34A)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pocket "${pocketName.isNotEmpty ? pocketName : 'My Pocket'}" ($pocketCurrency) will be queued as a pending intent.',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF15803D)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(reqCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final name = reqNameController.text.trim();
                      if (name.isEmpty) return;

                      setReqState(() => isSubmitting = true);
                      try {
                        final pocketPayload = {
                          'name': pocketName.isNotEmpty ? pocketName : name,
                          'type': pocketType.name,
                          'currency': pocketCurrency,
                          'balance': 0,
                          if (invitees != null && invitees.isNotEmpty) 'invitees': invitees,
                        };

                        final res = await ApiDataService().createInstitutionRequest(
                          name: name,
                          type: reqType,
                          countryCode: 'ID',
                          pocketPayload: pocketPayload,
                        );

                        final ticketCode = (res['ticketCode'] ?? res['ticket_code'] ?? 'REQ') as String;
                        if (!mounted) return;
                        if (reqCtx.mounted) {
                          Navigator.pop(reqCtx);
                        }
                        onSubmitted(ticketCode);
                      } catch (e) {
                        setReqState(() => isSubmitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed: $e')),
                          );
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTransferSheet({String? initialFromId}) {
    final pockets = _service.getAll();
    if (pockets.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('At least two pockets are required to transfer funds.')),
      );
      return;
    }

    String fromPocketId = initialFromId ?? pockets.first.id;
    String toPocketId = pockets.firstWhere((p) => p.id != fromPocketId).id;
    final amountController = TextEditingController();
    final notesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final fromPocket = pockets.firstWhere((p) => p.id == fromPocketId, orElse: () => pockets.first);
          final toPocket = pockets.firstWhere((p) => p.id == toPocketId, orElse: () => pockets.last);

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.swap_horiz, color: Colors.blue, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Transfer Between Pockets',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                              child: Text('${p.name} (${p.formattedBalance})'),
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
                              child: Text('${p.name} (${p.formattedBalance})'),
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
                    key: const ValueKey('transfer_amount_field'),
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Transfer Amount',
                      prefixText: '${fromPocket.currencySymbol} ',
                      border: const OutlineInputBorder(),
                      helperText: 'Available: ${fromPocket.formattedBalance}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('transfer_notes_field'),
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Optional)',
                      hintText: 'e.g. Monthly savings, ATM withdrawal',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    key: const ValueKey('confirm_transfer_button'),
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text.trim());
                      if (amt == null || amt <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a valid transfer amount.')),
                        );
                        return;
                      }
                      if (amt > fromPocket.balance) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Insufficient funds in ${fromPocket.name} (has ${fromPocket.formattedBalance})')),
                        );
                        return;
                      }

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
                      try {
                        await _service.transferBetweenPockets(
                          fromPocketId: fromPocketId,
                          toPocketId: toPocketId,
                          amount: amt,
                          notes: notesController.text.trim(),
                        );
                        if (mounted) {
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Transferred ${fromPocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), amt)} to ${toPocket.name}'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Transfer failed: $e')),
                          );
                        }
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
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Provider.of<ThemeProvider>(context);
    final allPockets = _service.getAll();
    final pockets = _selectedTypeFilter == null
        ? allPockets
        : allPockets.where((p) => p.type == _selectedTypeFilter).toList();
    final totalBalance = _service.getTotalBalance();

    double totalAvailableToSpend = 0.0;
    double totalReservedBills = 0.0;
    bool hasAnyAllocations = false;

    for (final p in allPockets) {
      final s = _service.getAllocationSummary(p);
      totalAvailableToSpend += s.availableToSpend;
      totalReservedBills += s.totalReservedBills;
      if (s.totalAllocated > 0) {
        hasAnyAllocations = true;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.pocketsTitle),
        elevation: 0,
        actions: [
          IconButton(
            key: const ValueKey('historical_balance_action'),
            tooltip: 'Historical Balance',
            icon: const Icon(Icons.show_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistoricalBalanceScreen(allPockets: allPockets),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Transfer Funds',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => _showTransferSheet(),
          ),
          IconButton(
            tooltip: 'Reconcile Balances',
            icon: const Icon(Icons.fact_check_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BalanceReconciliationScreen()),
              ).then((_) => _load());
            },
          ),
          IconButton(
            tooltip: 'My Requests',
            icon: const Icon(Icons.receipt_long),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MasterDataRequestsScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Contacts & Friends',
            icon: const Icon(Icons.people_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ContactsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPocketDialog(),
        icon: const Icon(Icons.add),
        label: Text(l10n.addPocket),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 100),
                    children: [
                      // Total balance header with Quick Actions
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l10n.totalBalance,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${allPockets.length} Pockets',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${theme.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), totalBalance)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (hasAnyAllocations) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.check_circle_outline, size: 12, color: Colors.greenAccent),
                                              SizedBox(width: 4),
                                              Text('Available to Spend', style: TextStyle(color: Colors.white70, fontSize: 11)),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${theme.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), totalAvailableToSpend)}',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(width: 1, height: 28, color: Colors.white24),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.lock_clock_outlined, size: 12, color: Colors.orangeAccent),
                                              SizedBox(width: 4),
                                              Text('Reserved for Bills', style: TextStyle(color: Colors.white70, fontSize: 11)),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${theme.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), totalReservedBills)}',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const ValueKey('transfer_pockets_quick_action'),
                                    onPressed: () => _showTransferSheet(),
                                    icon: const Icon(Icons.swap_horiz, color: Colors.white, size: 16),
                                    label: const Text('Transfer', style: TextStyle(color: Colors.white, fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Colors.white38),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const ValueKey('reconcile_pockets_quick_action'),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const BalanceReconciliationScreen()),
                                      ).then((_) => _load());
                                    },
                                    icon: const Icon(Icons.fact_check_outlined, color: Colors.white, size: 16),
                                    label: const Text('Reconcile', style: TextStyle(color: Colors.white, fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Colors.white38),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    key: const ValueKey('add_pocket_quick_action'),
                                    onPressed: () => _showPocketDialog(),
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text('Add', style: TextStyle(fontSize: 12)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Theme.of(context).primaryColor,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Filter chips by Pocket Type
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                key: const ValueKey('filter_all_pockets'),
                                label: Text('All (${allPockets.length})'),
                                selected: _selectedTypeFilter == null,
                                onSelected: (_) => setState(() => _selectedTypeFilter = null),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                key: const ValueKey('filter_cash_pockets'),
                                avatar: const Icon(Icons.wallet, size: 16),
                                label: Text('Cash (${allPockets.where((p) => p.type == PocketType.cash).length})'),
                                selected: _selectedTypeFilter == PocketType.cash,
                                onSelected: (_) => setState(() => _selectedTypeFilter = PocketType.cash),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                key: const ValueKey('filter_bank_pockets'),
                                avatar: const Icon(Icons.account_balance, size: 16),
                                label: Text('Bank (${allPockets.where((p) => p.type == PocketType.bank).length})'),
                                selected: _selectedTypeFilter == PocketType.bank,
                                onSelected: (_) => setState(() => _selectedTypeFilter = PocketType.bank),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                key: const ValueKey('filter_ewallet_pockets'),
                                avatar: const Icon(Icons.phone_android, size: 16),
                                label: Text('E-Wallet (${allPockets.where((p) => p.type == PocketType.ewallet).length})'),
                                selected: _selectedTypeFilter == PocketType.ewallet,
                                onSelected: (_) => setState(() => _selectedTypeFilter = PocketType.ewallet),
                              ),
                              const SizedBox(width: 8),
                              ActionChip(
                                key: const ValueKey('filter_shared_pools'),
                                avatar: const Icon(Icons.groups_rounded, size: 16, color: Colors.purple),
                                label: const Text('Shared Pools'),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const SharedWalletHubScreen()),
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                              ActionChip(
                                key: const ValueKey('reclaimer_chip'),
                                avatar: const Icon(Icons.auto_fix_high_rounded, size: 16, color: Color(0xFF0D9488)),
                                label: const Text('Reclaimer'),
                                onPressed: () {
                                  OrphanReclaimerSheet.show(context).then((_) => _load());
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Goal Pockets (Savings Envelopes & Milestones) Banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: InkWell(
                          key: const ValueKey('goal_pockets_banner'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const BudgetGoalScreen(initialTabIndex: 1)),
                            ).then((_) => _load());
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                colors: [
                                  Colors.indigo.shade800,
                                  Colors.deepPurple.shade700,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.indigo.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.savings_outlined, color: Colors.amberAccent, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Text(
                                            'Goal Pockets (Kantong Target)',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.amber.withValues(alpha: 0.25),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${_goalService.goals.length} Goals',
                                              style: const TextStyle(color: Colors.amberAccent, fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Milestones (25%-100%), shared collaborator envelopes & progress pacing',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.85),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 14),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Pocket list or Empty state
                      if (pockets.isEmpty)
                        _selectedTypeFilter != null
                            ? ContextAwareEmptyState(
                                icon: Icons.filter_alt_off_outlined,
                                iconColor: Colors.amber.shade700,
                                badgeText: 'Type: ${_selectedTypeFilter!.name}',
                                badgeColor: Colors.amber.shade700,
                                title: 'Clear Active Filters',
                                subtitle:
                                    'No ${_selectedTypeFilter!.name} pockets found. Clear the filter to display all your declared pockets.',
                                primaryButtonLabel: 'Clear Active Filters',
                                primaryButtonIcon: Icons.filter_list_off_rounded,
                                primaryButtonKey: const ValueKey('pocket_clear_filter_type_button'),
                                onPrimaryPressed: () => setState(() => _selectedTypeFilter = null),
                                secondaryButtonLabel: 'Add ${_selectedTypeFilter!.name} Pocket',
                                secondaryButtonIcon: Icons.add,
                                secondaryButtonKey: const ValueKey('pocket_add_typed_pocket_button'),
                                onSecondaryPressed: () => _showPocketDialog(),
                              )
                            : ContextAwareEmptyState(
                                icon: Icons.account_balance_wallet_outlined,
                                iconColor: AppColors.incomeGreen,
                                badgeText: 'No Pockets Declared',
                                badgeColor: AppColors.incomeGreen,
                                title: 'Create First Pocket',
                                subtitle:
                                    'Pockets organize your cash, bank accounts, and e-wallets. Declare your first pocket to start tracking money.',
                                primaryButtonLabel: 'Create First Pocket',
                                primaryButtonIcon: Icons.add,
                                primaryButtonKey: const ValueKey('create_first_pocket_button'),
                                onPrimaryPressed: () => _showPocketDialog(),
                              )
                      else
                        ...pockets.map((pocket) => _PocketCard(
                              key: ValueKey('pocket_card_${pocket.id}'),
                              pocket: pocket,
                              summary: _service.getAllocationSummary(pocket),
                              onEdit: () => _showPocketDialog(existing: pocket),
                              onDelete: () => _deletePocket(pocket),
                              onTransfer: () => _showTransferSheet(initialFromId: pocket.id),
                              onRefresh: _load,
                            )),
                    ],
                  ),
                ),
    );
  }
}

class _PocketCard extends StatelessWidget {
  final Pocket pocket;
  final PocketAllocationSummary? summary;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTransfer;
  final VoidCallback? onRefresh;

  const _PocketCard({
    super.key,
    required this.pocket,
    this.summary,
    required this.onEdit,
    required this.onDelete,
    required this.onTransfer,
    this.onRefresh,
  });

  IconData get _typeIcon {
    switch (pocket.type) {
      case PocketType.bank:
        return Icons.account_balance;
      case PocketType.ewallet:
        return Icons.phone_android;
      default:
        return Icons.wallet;
    }
  }

  Color get _typeColor {
    switch (pocket.type) {
      case PocketType.bank:
        return Colors.blue;
      case PocketType.ewallet:
        return Colors.purple;
      default:
        return Colors.green;
    }
  }

  String _typeLabel(AppLocalizations l10n) {
    switch (pocket.type) {
      case PocketType.bank:
        return l10n.pocketTypeBank;
      case PocketType.ewallet:
        return l10n.pocketTypeEwallet;
      default:
        return l10n.pocketTypeCash;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final allocSummary = summary ?? PocketService().getAllocationSummary(pocket);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SubpocketDetailScreen(pocket: pocket),
            ),
          );
        },
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: _typeColor.withValues(alpha: 0.15),
          child: Icon(_typeIcon, color: _typeColor),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                pocket.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (allocSummary.totalAllocated > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pie_chart_outline, size: 10, color: Colors.blueGrey),
                    const SizedBox(width: 3),
                    Text(
                      '${allocSummary.totalEnvelopesCount} allocations',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.blueGrey),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _typeLabel(l10n),
                  style: TextStyle(color: _typeColor, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              if (pocket.institutionId != null) ...[
                InstitutionBadge(institutionName: pocket.institutionId!, size: 16),
                const SizedBox(width: 4),
              ],
              if (pocket.isShared) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.groups_rounded, size: 11, color: Colors.purple),
                      const SizedBox(width: 2),
                      Text(
                        'Shared (${pocket.memberCount})',
                        style: const TextStyle(color: Colors.purple, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
              if (allocSummary.totalReservedBills > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_clock_outlined, size: 10, color: Colors.orange),
                      const SizedBox(width: 2),
                      Text(
                        'Bills: ${pocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), allocSummary.totalReservedBills)}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange),
                      ),
                    ],
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  pocket.institutionId != null
                      ? '${pocket.institutionId!} • ${pocket.currency}'
                      : pocket.currency,
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  pocket.formattedBalance,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: pocket.balance >= 0 ? Colors.green[700] : Colors.red,
                  ),
                ),
                if (allocSummary.totalAllocated > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    allocSummary.isOverallocated
                        ? '⚠️ Over-allocated'
                        : 'Avail: ${pocket.currencySymbol} ${PeepMask.fmt(NumberFormat('#,###'), allocSummary.availableToSpend)}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: allocSummary.isOverallocated ? Colors.red[800] : Colors.teal[800],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: 4),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'view') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SubpocketDetailScreen(pocket: pocket),
                    ),
                  );
                } else if (value == 'history') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HistoricalBalanceScreen(
                        initialPocket: pocket,
                        allPockets: PocketService().getAll(),
                      ),
                    ),
                  );
                } else if (value == 'allocations') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SubpocketDetailScreen(pocket: pocket, initialTabIndex: 1),
                    ),
                  );
                } else if (value == 'reconcile') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BalanceReconciliationScreen(initialPocket: pocket),
                    ),
                  );
                } else if (value == 'import_statement') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EStatementImportScreen(initialPocket: pocket),
                    ),
                  ).then((_) => onRefresh?.call());
                } else if (value == 'transfer') {
                  onTransfer();
                } else if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'view',
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long, size: 18),
                      SizedBox(width: 8),
                      Text('View Transactions'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'history',
                  child: Row(
                    children: [
                      Icon(Icons.show_chart, size: 18, color: Colors.indigo),
                      SizedBox(width: 8),
                      Text('Balance History & Chart'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'allocations',
                  child: Row(
                    children: [
                      Icon(Icons.pie_chart_outline, size: 18, color: Colors.teal),
                      SizedBox(width: 8),
                      Text('Envelopes & Reservations'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'reconcile',
                  child: Row(
                    children: [
                      Icon(Icons.fact_check_outlined, size: 18, color: Color(0xFF2563EB)),
                      SizedBox(width: 8),
                      Text('Reconcile Balance'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'import_statement',
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long, size: 18, color: Color(0xFF059669)),
                      SizedBox(width: 8),
                      Text('Import E-Statement'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'transfer',
                  child: Row(
                    children: [
                      Icon(Icons.swap_horiz, size: 18),
                      SizedBox(width: 8),
                      Text('Transfer From'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      const Icon(Icons.edit, size: 18),
                      const SizedBox(width: 8),
                      Text(l10n.edit),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete, color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Text(l10n.delete, style: const TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
