import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/pdf_passcode_entry.dart';
import 'package:peggy/domain/services/estatement_passcode_keychain_service.dart';
import 'package:peggy/domain/services/pdf_statement_extractor_service.dart';

/// Screen allowing users to securely manage their on-device banking PDF passcodes
/// stored in flutter_secure_storage (hardware keystore / secure enclave).
class PdfPasscodeKeychainScreen extends StatefulWidget {
  const PdfPasscodeKeychainScreen({super.key});

  @override
  State<PdfPasscodeKeychainScreen> createState() => _PdfPasscodeKeychainScreenState();
}

class _PdfPasscodeKeychainScreenState extends State<PdfPasscodeKeychainScreen> {
  final EStatementPasscodeKeychainService _keychainService = EStatementPasscodeKeychainService();
  final PdfStatementExtractorService _extractorService = PdfStatementExtractorService();

  List<PdfPasscodeEntry> _passcodes = [];
  bool _isLoading = true;
  final Set<String> _revealedPasscodeIds = {};
  Timer? _autoHideTimer;

  @override
  void initState() {
    super.initState();
    _loadPasscodes();
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPasscodes() async {
    setState(() => _isLoading = true);
    final list = await _keychainService.getAllPasscodes(forceRefresh: true);
    if (mounted) {
      setState(() {
        _passcodes = list;
        _isLoading = false;
      });
    }
  }

  void _toggleReveal(String id) {
    setState(() {
      if (_revealedPasscodeIds.contains(id)) {
        _revealedPasscodeIds.remove(id);
      } else {
        _revealedPasscodeIds.add(id);
        // Auto hide after 8 seconds for security
        _autoHideTimer?.cancel();
        _autoHideTimer = Timer(const Duration(seconds: 8), () {
          if (mounted) {
            setState(() => _revealedPasscodeIds.clear());
          }
        });
      }
    });
  }

  Future<void> _testPasscode(PdfPasscodeEntry entry) async {
    if (entry.passcode == null) return;

    // Generate sample PDF for this bank
    final samplePdf = _extractorService.createSampleEncryptedPdf(
      bankName: entry.bankName,
      password: entry.passcode!,
      statementContent: '01/10/2026 TRSF E-BANKING CR 1,000,000.00 CR\n05/10/2026 QRIS CAFE 45,000.00 DB',
      formatHint: entry.formatHint,
    );

    final res = await _extractorService.unlockAndExtract(
      pdfBytes: samplePdf,
      password: entry.passcode!,
    );

    if (!mounted) return;

    if (res.success) {
      await _keychainService.recordUse(entry.id);
      await _loadPasscodes();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Test Passed! Unlocked ${entry.bankName} sample in ${res.executionTimeMs}ms.'),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification Failed: ${res.errorMessage}'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _setDefault(PdfPasscodeEntry entry) async {
    await _keychainService.setDefault(entry.id);
    await _loadPasscodes();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${entry.label} is now the default 1-tap unlock passcode.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deletePasscode(PdfPasscodeEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Stored Passcode?'),
        content: Text('Remove "${entry.label}" from hardware keystore? You will need to type it manually when importing ${entry.bankName} statements.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _keychainService.deletePasscode(entry.id);
      await _loadPasscodes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed ${entry.label} from secure storage.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showAddOrEditPasscodeSheet({PdfPasscodeEntry? existingEntry}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _AddPasscodeSheet(
        existingEntry: existingEntry,
        onSaved: () async {
          await _loadPasscodes();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Passcode Keychain', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Bank Passcode',
            onPressed: () => _showAddOrEditPasscodeSheet(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPasscodes,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                children: [
                  _buildSecurityHeroCard(isDark),
                  const SizedBox(height: 16),
                  _buildSummaryStatsBar(isDark),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SAVED BANK PASSCODES (${_passcodes.length})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: isDark ? Colors.grey[400] : Colors.grey[700],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showAddOrEditPasscodeSheet(),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text('Add Bank', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_passcodes.isEmpty)
                    _buildEmptyState(isDark)
                  else
                    ..._passcodes.map((e) => _buildPasscodeCard(e, isDark)),
                  const SizedBox(height: 24),
                  _buildBankConventionsGuide(isDark),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildSecurityHeroCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [const Color(0xFF003D79), const Color(0xFF005BAC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shield_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1-Tap E-Statement Auto-Unlock',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    Text(
                      'Hardware Keystore & Secure Enclave Protection',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF10B981), width: 1),
                ),
                child: const Text('AES-256', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Stores your banking statement passwords (e.g. Date of Birth format DDMMYYYY) encrypted strictly on this device. Peggy auto-detects the bank and unlocks protected e-statements with zero manual password typing.',
            style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStatsBar(bool isDark) {
    final totalUnlocks = _passcodes.fold<int>(0, (sum, e) => sum + e.useCount);
    final defaultEntry = _passcodes.where((e) => e.isDefault).firstOrNull;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white12 : Colors.grey[200]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatColumn('Saved Banks', '${_passcodes.length}', Icons.account_balance, Colors.blue),
          Container(width: 1, height: 28, color: Colors.grey.withOpacity(0.2)),
          _buildStatColumn('Total Unlocks', '$totalUnlocks', Icons.lock_open, const Color(0xFF10B981)),
          Container(width: 1, height: 28, color: Colors.grey.withOpacity(0.2)),
          _buildStatColumn('Default Bank', defaultEntry?.preset.shortCode ?? 'None', Icons.star, Colors.amber),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  Widget _buildPasscodeCard(PdfPasscodeEntry entry, bool isDark) {
    final isRevealed = _revealedPasscodeIds.contains(entry.id);
    final preset = entry.preset;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: entry.isDefault ? preset.primaryColor.withOpacity(0.4) : (isDark ? Colors.white12 : Colors.grey[200]!),
          width: entry.isDefault ? 1.5 : 1.0,
        ),
      ),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: preset.primaryColor.withOpacity(0.15),
                  child: Text(
                    preset.shortCode,
                    style: TextStyle(
                      color: preset.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.label,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (entry.isDefault) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.star, size: 10, color: Colors.amber),
                                  SizedBox(width: 2),
                                  Text('DEFAULT', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 9)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.bankName,
                        style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 18),
                  onSelected: (val) {
                    if (val == 'test') _testPasscode(entry);
                    if (val == 'default') _setDefault(entry);
                    if (val == 'edit') _showAddOrEditPasscodeSheet(existingEntry: entry);
                    if (val == 'delete') _deletePasscode(entry);
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'test',
                      child: Row(
                        children: [
                          Icon(Icons.play_circle_outline, size: 18, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Test Unlock'),
                        ],
                      ),
                    ),
                    if (!entry.isDefault)
                      const PopupMenuItem(
                        value: 'default',
                        child: Row(
                          children: [
                            Icon(Icons.star_outline, size: 18, color: Colors.amber),
                            SizedBox(width: 8),
                            Text('Set as Default'),
                          ],
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit Entry'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_outline, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRevealed ? (entry.passcode ?? '••••••••') : entry.maskedPasscode,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: isRevealed ? 2.0 : 1.0,
                            color: isRevealed ? preset.primaryColor : (isDark ? Colors.white : Colors.black87),
                          ),
                        ),
                        if (isRevealed && entry.formattedDob != null)
                          Text('DOB: ${entry.formattedDob}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(isRevealed ? Icons.visibility_off : Icons.visibility, size: 18),
                    tooltip: isRevealed ? 'Hide' : 'Reveal Passcode',
                    onPressed: () => _toggleReveal(entry.id),
                    visualDensity: VisualDensity.compact,
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _testPasscode(entry),
                    icon: const Icon(Icons.flash_on, size: 14, color: AppColors.accent),
                    label: const Text('Test', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Format: ${entry.formatHint} • Used ${entry.useCount} times',
                  style: TextStyle(fontSize: 10, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                ),
                if (entry.lastUsedAt != null)
                  Text(
                    'Last used: ${DateFormat('dd MMM yyyy').format(entry.lastUsedAt!)}',
                    style: TextStyle(fontSize: 10, color: isDark ? Colors.grey[500] : Colors.grey[500]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white12 : Colors.grey[200]!),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.accent.withOpacity(0.12),
            child: const Icon(Icons.key_off_outlined, size: 32, color: AppColors.accent),
          ),
          const SizedBox(height: 12),
          const Text('No Bank Passcodes Saved Yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 6),
          const Text(
            'Save your banking date of birth (DDMMYYYY) or PDF passcode once to unlock BCA, Mandiri, BRI, and BNI statements in 1-tap.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkBg,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            onPressed: () => _showAddOrEditPasscodeSheet(),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add My First Bank Passcode'),
          ),
        ],
      ),
    );
  }

  Widget _buildBankConventionsGuide(bool isDark) {
    return Card(
      elevation: 0,
      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.white12 : Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline, size: 18, color: Colors.blue),
                const SizedBox(width: 8),
                const Text('Standard Indonesian Bank PDF Conventions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 10),
            _buildConventionRow('BCA', 'Tanggal Lahir format DDMMYYYY (cth: 24051995)', const Color(0xFF005BAC)),
            _buildConventionRow('Mandiri', 'Tanggal Lahir format DDMMYYYY (cth: 15081992)', const Color(0xFF003D79)),
            _buildConventionRow('BRI / BRImo', 'Tanggal Lahir format DDMMYYYY (cth: 01011990)', const Color(0xFF00529C)),
            _buildConventionRow('BNI', 'Tanggal Lahir format DDMMYYYY (cth: 17081988)', const Color(0xFF006677)),
            _buildConventionRow('CIMB / Jenius', 'Tanggal Lahir format DDMMYYYY (cth: 12101994)', const Color(0xFF7D0000)),
          ],
        ),
      ),
    );
  }

  Widget _buildConventionRow(String bank, String rule, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(bank, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(rule, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}

/// Interactive modal sheet to add or update a bank PDF passcode
class _AddPasscodeSheet extends StatefulWidget {
  final PdfPasscodeEntry? existingEntry;
  final VoidCallback onSaved;

  const _AddPasscodeSheet({this.existingEntry, required this.onSaved});

  @override
  State<_AddPasscodeSheet> createState() => _AddPasscodeSheetState();
}

class _AddPasscodeSheetState extends State<_AddPasscodeSheet> {
  final EStatementPasscodeKeychainService _keychainService = EStatementPasscodeKeychainService();
  final _formKey = GlobalKey<FormState>();

  late String _selectedBankId;
  late TextEditingController _labelController;
  late TextEditingController _passcodeController;
  late String _formatHint;
  late bool _isDefault;
  bool _obscurePasscode = true;

  @override
  void initState() {
    super.initState();
    final entry = widget.existingEntry;
    _selectedBankId = entry?.bankId ?? BankPreset.presets.first.id;
    _labelController = TextEditingController(
      text: entry?.label ?? '${BankPreset.findById(_selectedBankId).name} Passcode',
    );
    _passcodeController = TextEditingController(text: entry?.passcode ?? '');
    _formatHint = entry?.formatHint ?? 'DDMMYYYY';
    _isDefault = entry?.isDefault ?? false;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _passcodeController.dispose();
    super.dispose();
  }

  void _onBankChanged(String newBankId) {
    setState(() {
      _selectedBankId = newBankId;
      final preset = BankPreset.findById(newBankId);
      _labelController.text = '${preset.shortCode} e-Statement Passcode';
      _formatHint = preset.defaultFormat;
    });
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = DateTime(1995, 5, 24);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1930),
      lastDate: now,
      helpText: 'SELECT YOUR DATE OF BIRTH',
    );

    if (picked != null) {
      final dobStr = EStatementPasscodeKeychainService.formatAsDob(picked);
      setState(() {
        _passcodeController.text = dobStr;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final preset = BankPreset.findById(_selectedBankId);
    final cleanPasscode = _passcodeController.text.trim();
    final label = _labelController.text.trim();

    if (widget.existingEntry != null) {
      final updated = widget.existingEntry!.copyWith(
        bankId: _selectedBankId,
        bankName: preset.name,
        label: label,
        formatHint: _formatHint,
        isDefault: _isDefault,
      );
      await _keychainService.updatePasscode(updated, newPasscode: cleanPasscode);
    } else {
      await _keychainService.savePasscode(
        bankId: _selectedBankId,
        bankName: preset.name,
        label: label,
        passcode: cleanPasscode,
        formatHint: _formatHint,
        isDefault: _isDefault,
      );
    }

    widget.onSaved();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final preset = BankPreset.findById(_selectedBankId);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: preset.primaryColor.withOpacity(0.15),
                    child: Text(
                      preset.shortCode,
                      style: TextStyle(color: preset.primaryColor, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.existingEntry == null ? 'Add Bank PDF Passcode' : 'Edit Stored Passcode',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Select Bank', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedBankId,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                items: BankPreset.presets.map((b) {
                  return DropdownMenuItem(
                    value: b.id,
                    child: Row(
                      children: [
                        Text(b.shortCode, style: TextStyle(color: b.primaryColor, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        Text(b.name, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) _onBankChanged(val);
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _labelController,
                decoration: InputDecoration(
                  labelText: 'Label / Nickname',
                  hintText: 'e.g. My BCA Account DOB',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a label' : null,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Passcode (Date of Birth)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  if (_formatHint == 'DDMMYYYY')
                    TextButton.icon(
                      onPressed: _pickDateOfBirth,
                      icon: const Icon(Icons.cake_outlined, size: 16),
                      label: const Text('Pick Date', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              TextFormField(
                controller: _passcodeController,
                obscureText: _obscurePasscode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: InputDecoration(
                  hintText: 'e.g. 24051995 (DDMMYYYY)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePasscode ? Icons.visibility : Icons.visibility_off, size: 20),
                    onPressed: () => setState(() => _obscurePasscode = !_obscurePasscode),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter the statement passcode';
                  if (_formatHint == 'DDMMYYYY') {
                    if (!EStatementPasscodeKeychainService.isValidDob(val)) {
                      return 'Must be valid 8-digit DOB (DDMMYYYY), e.g. 24051995';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 6),
              Text(
                preset.hint,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              SwitchListTile(
                title: const Text('Set as Default Passcode', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('Tries this passcode first for all encrypted statements', style: TextStyle(fontSize: 11)),
                value: _isDefault,
                onChanged: (val) => setState(() => _isDefault = val),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: preset.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _submit,
                icon: const Icon(Icons.lock_outline, size: 18),
                label: Text(
                  widget.existingEntry == null ? 'Save to Secure Keychain' : 'Update Passcode',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
