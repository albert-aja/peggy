import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:peggy/data/models/encrypted_backup_models.dart';
import 'package:peggy/domain/services/backup_restore_service.dart';

class EncryptedBackupRestoreScreen extends StatefulWidget {
  final BackupRestoreService? backupService;

  const EncryptedBackupRestoreScreen({
    super.key,
    this.backupService,
  });

  @override
  State<EncryptedBackupRestoreScreen> createState() => _EncryptedBackupRestoreScreenState();
}

class _EncryptedBackupRestoreScreenState extends State<EncryptedBackupRestoreScreen>
    with SingleTickerProviderStateMixin {
  late final BackupRestoreService _backupService;
  late final TabController _tabController;

  // Database active summary
  bool _isLoadingSummary = true;
  Map<String, dynamic> _dbSummary = {};

  // Tab 1: Create Backup state
  BackupScope _selectedScope = BackupScope.full;
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _confirmPassphraseController = TextEditingController();
  final TextEditingController _hintController = TextEditingController();
  bool _hidePassphrase = true;
  bool _isCreatingBackup = false;
  ({BackupMetadata metadata, String containerJson, String? savedFilePath})? _lastCreatedBackup;

  // Tab 2: Restore state
  String? _selectedBackupContent;
  String? _selectedBackupName;
  int? _selectedBackupSize;
  final TextEditingController _restorePassphraseController = TextEditingController();
  bool _hideRestorePassphrase = true;
  bool _isInspecting = false;
  BackupInspectionResult? _inspectionResult;
  RestoreStrategy _restoreStrategy = RestoreStrategy.replace;
  bool _createSafetyRollback = true;
  bool _isRestoring = false;
  RestoreResult? _lastRestoreResult;

  // Tab 3: Local Snapshots
  bool _isLoadingSnapshots = true;
  List<LocalBackupSnapshotItem> _localSnapshots = [];

  @override
  void initState() {
    super.initState();
    _backupService = widget.backupService ?? BackupRestoreService();
    _tabController = TabController(length: 3, vsync: this);
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _passphraseController.dispose();
    _confirmPassphraseController.dispose();
    _hintController.dispose();
    _restorePassphraseController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadDbSummary(),
      _loadSnapshots(),
    ]);
  }

  Future<void> _loadDbSummary() async {
    setState(() => _isLoadingSummary = true);
    try {
      final summary = await _backupService.getDatabaseSummary();
      if (mounted) {
        setState(() {
          _dbSummary = summary;
          _isLoadingSummary = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingSummary = false);
    }
  }

  Future<void> _loadSnapshots() async {
    setState(() => _isLoadingSnapshots = true);
    try {
      final list = await _backupService.listLocalSnapshots();
      if (mounted) {
        setState(() {
          _localSnapshots = list;
          _isLoadingSnapshots = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingSnapshots = false);
    }
  }

  // --- ACTIONS: CREATE BACKUP ---
  Future<void> _handleCreateBackup() async {
    final pass = _passphraseController.text;
    final confirm = _confirmPassphraseController.text;

    if (pass.length < 6) {
      _showSnackbar('Passphrase must be at least 6 characters for AES-256 security.');
      return;
    }
    if (pass != confirm) {
      _showSnackbar('Passphrase and Confirmation do not match.');
      return;
    }

    setState(() => _isCreatingBackup = true);

    try {
      final result = await _backupService.createEncryptedBackup(
        passphrase: pass,
        hint: _hintController.text.trim().isEmpty ? null : _hintController.text.trim(),
        scope: _selectedScope,
        saveToLocalDisk: true,
      );

      if (mounted) {
        setState(() {
          _lastCreatedBackup = result;
          _isCreatingBackup = false;
        });
        _loadSnapshots();
        _showSnackbar('Encrypted backup generated & saved locally!');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreatingBackup = false);
        _showSnackbar('Backup creation failed: ${e.toString()}');
      }
    }
  }

  // --- ACTIONS: PICK FILE & RESTORE ---
  Future<void> _pickBackupFile() async {
    try {
      final res = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['peggybak', 'json', 'enc'],
        withData: true,
      );

      if (res != null && res.files.isNotEmpty) {
        final picked = res.files.first;
        String content = '';
        if (picked.bytes != null) {
          content = utf8.decode(picked.bytes!);
        } else if (picked.path != null) {
          content = await File(picked.path!).readAsString();
        }

        if (content.isNotEmpty) {
          setState(() {
            _selectedBackupContent = content;
            _selectedBackupName = picked.name;
            _selectedBackupSize = picked.size;
            _inspectionResult = null;
            _lastRestoreResult = null;
          });
        }
      }
    } catch (e) {
      _showSnackbar('Failed to pick file: $e');
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.contains('PEGGY_ENC_BACKUP_V1')) {
      setState(() {
        _selectedBackupContent = data.text;
        _selectedBackupName = 'Pasted Snapshot (${data.text!.length} bytes)';
        _selectedBackupSize = utf8.encode(data.text!).length;
        _inspectionResult = null;
        _lastRestoreResult = null;
      });
      _showSnackbar('Encrypted container pasted from clipboard.');
    } else {
      _showSnackbar('Clipboard does not contain a valid Peggy backup format.');
    }
  }

  Future<void> _inspectSelectedBackup() async {
    if (_selectedBackupContent == null) {
      _showSnackbar('Please select or paste a backup container first.');
      return;
    }
    final pass = _restorePassphraseController.text;
    if (pass.isEmpty) {
      _showSnackbar('Enter the encryption passphrase to decrypt and inspect.');
      return;
    }

    setState(() => _isInspecting = true);
    final inspect = await _backupService.inspectBackup(
      containerJson: _selectedBackupContent!,
      passphrase: pass,
    );

    if (mounted) {
      setState(() {
        _inspectionResult = inspect;
        _isInspecting = false;
      });

      if (!inspect.isPassphraseValid) {
        _showSnackbar(inspect.errorMessage ?? 'Incorrect passphrase or tampered file.');
      }
    }
  }

  Future<void> _executeRestore() async {
    if (_selectedBackupContent == null || _inspectionResult == null || !_inspectionResult!.isSuccess) {
      _showSnackbar('Inspect and decrypt backup successfully before restoring.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber),
            SizedBox(width: 8),
            Text('Confirm Restore'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _restoreStrategy == RestoreStrategy.replace
                  ? 'This will WIPE current local SQLite tables and replace them with the data from this backup.'
                  : 'This will MERGE rows into the local database, overwriting matching IDs.',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            if (_createSafetyRollback)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.security, size: 16, color: Colors.green),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'A pre-restore safety rollback snapshot will be generated automatically.',
                        style: TextStyle(fontSize: 12, color: Colors.green),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _restoreStrategy == RestoreStrategy.replace ? Colors.red.shade700 : Colors.teal,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_restoreStrategy == RestoreStrategy.replace ? 'Wipe & Restore' : 'Merge & Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isRestoring = true);

    final res = await _backupService.restoreFromBackup(
      containerJson: _selectedBackupContent!,
      passphrase: _restorePassphraseController.text,
      strategy: _restoreStrategy,
      createSafetySnapshot: _createSafetyRollback,
    );

    if (mounted) {
      setState(() {
        _lastRestoreResult = res;
        _isRestoring = false;
      });

      await _loadDbSummary();
      await _loadSnapshots();

      if (res.isSuccess) {
        _showSnackbar('Database & preferences restored successfully! (${res.totalRestoredRecords} records)');
      } else {
        _showSnackbar('Restore failed: ${res.errorMessage}');
      }
    }
  }

  void _loadSnapshotIntoRestore(LocalBackupSnapshotItem item) async {
    try {
      final file = File(item.filePath);
      final content = await file.readAsString();
      setState(() {
        _selectedBackupContent = content;
        _selectedBackupName = item.fileName;
        _selectedBackupSize = item.fileSizeBytes;
        _inspectionResult = null;
        _lastRestoreResult = null;
        if (item.hint != null) {
          _restorePassphraseController.text = '';
        }
      });
      _tabController.animateTo(1);
      _showSnackbar('Loaded "${item.fileName}" into Restore tab.');
    } catch (e) {
      _showSnackbar('Failed to read snapshot file: $e');
    }
  }

  void _showSnackbar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // --- BUILD UI ---
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Encrypted Backup & Restore'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.tealAccent.shade700,
          tabs: const [
            Tab(icon: Icon(Icons.lock_clock_outlined), text: 'Create'),
            Tab(icon: Icon(Icons.settings_backup_restore_rounded), text: 'Restore'),
            Tab(icon: Icon(Icons.folder_zip_outlined), text: 'Snapshots'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildHeroHeader(theme, isDark),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCreateTab(theme, isDark),
                _buildRestoreTab(theme, isDark),
                _buildSnapshotsTab(theme, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.teal.shade50,
        border: Border(bottom: BorderSide(color: theme.dividerColor.withOpacity(0.2))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.teal.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.enhanced_encryption_rounded, color: Colors.teal, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AES-256 On-Device Snapshot Engine',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      'Zero cloud dependency • PBKDF2-HMAC-SHA256 • HMAC Authentication',
                      style: TextStyle(fontSize: 11, color: theme.textTheme.bodySmall?.color),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildBadge('AES-256-CBC', Colors.teal),
                const SizedBox(width: 6),
                _buildBadge('PBKDF2 10,000 Iterations', Colors.blue),
                const SizedBox(width: 6),
                _buildBadge('Tamper-Proof HMAC', Colors.indigo),
                const SizedBox(width: 6),
                _buildBadge('100% Offline', Colors.deepPurple),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  // --- TAB 1: CREATE BACKUP ---
  Widget _buildCreateTab(ThemeData theme, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Live DB Summary Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.dividerColor.withOpacity(0.2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ACTIVE LOCAL STORAGE STATE',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: _loadDbSummary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_isLoadingSummary)
                  const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator(strokeWidth: 2)))
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryStat(
                        icon: Icons.storage_rounded,
                        value: '${_dbSummary['total_tables'] ?? 0}',
                        label: 'SQLite Tables',
                        color: Colors.blue,
                      ),
                      _buildSummaryStat(
                        icon: Icons.receipt_long,
                        value: '${_dbSummary['total_db_records'] ?? 0}',
                        label: 'Total Rows',
                        color: Colors.teal,
                      ),
                      _buildSummaryStat(
                        icon: Icons.tune,
                        value: '${_dbSummary['preferences_count'] ?? 0}',
                        label: 'Preferences',
                        color: Colors.orange,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Scope Selector
        const Text(
          'BACKUP SCOPE',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        SegmentedButton<BackupScope>(
          segments: [
            ButtonSegment(
              value: BackupScope.full,
              label: const Text('Full Backup', style: TextStyle(fontSize: 12)),
              icon: const Icon(Icons.all_inclusive, size: 16),
            ),
            ButtonSegment(
              value: BackupScope.databaseOnly,
              label: const Text('DB Only', style: TextStyle(fontSize: 12)),
              icon: const Icon(Icons.storage, size: 16),
            ),
            ButtonSegment(
              value: BackupScope.preferencesOnly,
              label: const Text('Prefs Only', style: TextStyle(fontSize: 12)),
              icon: const Icon(Icons.tune, size: 16),
            ),
          ],
          selected: {_selectedScope},
          onSelectionChanged: (set) {
            setState(() => _selectedScope = set.first);
          },
        ),

        const SizedBox(height: 20),

        // Passphrase Section
        const Text(
          'ENCRYPTION PASSPHRASE',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _passphraseController,
          obscureText: _hidePassphrase,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Master Passphrase',
            hintText: 'Enter strong password (min 6 characters)',
            prefixIcon: const Icon(Icons.password_rounded),
            suffixIcon: IconButton(
              icon: Icon(_hidePassphrase ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _hidePassphrase = !_hidePassphrase),
            ),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _confirmPassphraseController,
          obscureText: _hidePassphrase,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Confirm Passphrase',
            prefixIcon: const Icon(Icons.check_circle_outline),
            border: const OutlineInputBorder(),
            errorText: (_confirmPassphraseController.text.isNotEmpty &&
                    _confirmPassphraseController.text != _passphraseController.text)
                ? 'Passphrases do not match'
                : null,
          ),
        ),

        const SizedBox(height: 10),
        _buildPasswordStrengthGauge(_passphraseController.text),

        const SizedBox(height: 12),
        TextField(
          controller: _hintController,
          decoration: const InputDecoration(
            labelText: 'Password Hint (Optional)',
            hintText: 'e.g. My childhood street name',
            prefixIcon: const Icon(Icons.lightbulb_outline),
            helperText: 'Saved unencrypted in file header to remind you',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 20),

        ElevatedButton.icon(
          onPressed: _isCreatingBackup ? null : _handleCreateBackup,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: _isCreatingBackup
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.lock_outline),
          label: Text(
            _isCreatingBackup ? 'Encrypting & Packaging...' : 'Generate AES-256 Snapshot',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),

        if (_lastCreatedBackup != null) ...[
          const SizedBox(height: 20),
          _buildCreatedBackupSuccessCard(theme, isDark),
        ],
      ],
    );
  }

  Widget _buildSummaryStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildPasswordStrengthGauge(String pass) {
    if (pass.isEmpty) return const SizedBox.shrink();

    int score = 0;
    if (pass.length >= 6) score++;
    if (pass.length >= 10) score++;
    if (RegExp(r'[0-9]').hasMatch(pass)) score++;
    if (RegExp(r'[A-Z]').hasMatch(pass) && RegExp(r'[a-z]').hasMatch(pass)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(pass)) score++;

    Color color = Colors.red;
    String label = 'Weak';
    if (score >= 4) {
      color = Colors.green;
      label = 'Strong';
    } else if (score >= 2) {
      color = Colors.amber.shade700;
      label = 'Moderate';
    }

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 5.0,
              backgroundColor: Colors.grey.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Strength: $label',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }

  Widget _buildCreatedBackupSuccessCard(ThemeData theme, bool isDark) {
    final meta = _lastCreatedBackup!.metadata;
    final path = _lastCreatedBackup!.savedFilePath;
    final bytesLength = utf8.encode(_lastCreatedBackup!.containerJson).length;

    return Card(
      elevation: 0,
      color: Colors.teal.withOpacity(0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.teal.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.teal, size: 22),
                SizedBox(width: 8),
                Text(
                  'Encrypted Snapshot Ready',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.teal),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Records: ${meta.totalRecords} across ${meta.totalTables} SQLite tables'),
            Text('Preferences: ${meta.totalPreferences} stored values'),
            Text('File Size: ${(bytesLength / 1024).toStringAsFixed(1)} KB'),
            if (path != null) ...[
              const SizedBox(height: 4),
              Text(
                'Location: $path',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy Container'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _lastCreatedBackup!.containerJson));
                    _showSnackbar('Container JSON copied to clipboard.');
                  },
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.forward, size: 16),
                  label: const Text('Inspect in Restore'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                  onPressed: () {
                    setState(() {
                      _selectedBackupContent = _lastCreatedBackup!.containerJson;
                      _selectedBackupName = path != null ? path.split(Platform.pathSeparator).last : 'Generated Backup';
                      _selectedBackupSize = bytesLength;
                      _restorePassphraseController.text = _passphraseController.text;
                    });
                    _tabController.animateTo(1);
                    _inspectSelectedBackup();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 2: RESTORE BACKUP ---
  Widget _buildRestoreTab(ThemeData theme, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // File Source Pickers
        const Text(
          'SELECT BACKUP CONTAINER',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.folder_open),
                label: const Text('Pick .peggybak File'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                onPressed: _pickBackupFile,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.paste_rounded),
                label: const Text('Paste Container'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                onPressed: _pasteFromClipboard,
              ),
            ),
          ],
        ),

        if (_selectedBackupName != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.dividerColor.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.insert_drive_file, color: Colors.teal),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedBackupName!,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_selectedBackupSize != null)
                        Text(
                          '${(_selectedBackupSize! / 1024).toStringAsFixed(1)} KB',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    setState(() {
                      _selectedBackupContent = null;
                      _selectedBackupName = null;
                      _selectedBackupSize = null;
                      _inspectionResult = null;
                      _lastRestoreResult = null;
                    });
                  },
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),

        // Passphrase Section
        const Text(
          'DECRYPTION PASSPHRASE',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _restorePassphraseController,
          obscureText: _hideRestorePassphrase,
          decoration: InputDecoration(
            labelText: 'Enter Passphrase',
            prefixIcon: const Icon(Icons.key_rounded),
            suffixIcon: IconButton(
              icon: Icon(_hideRestorePassphrase ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _hideRestorePassphrase = !_hideRestorePassphrase),
            ),
            border: const OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 14),

        ElevatedButton.icon(
          onPressed: (_selectedBackupContent == null || _isInspecting) ? null : _inspectSelectedBackup,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: _isInspecting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.search_rounded),
          label: Text(_isInspecting ? 'Decrypting & Verifying...' : 'Inspect & Decrypt Snapshot'),
        ),

        // Inspection Details
        if (_inspectionResult != null) ...[
          const SizedBox(height: 20),
          _buildInspectionResultCard(theme, isDark),
        ],

        // Restore Action Card
        if (_inspectionResult != null && _inspectionResult!.isSuccess) ...[
          const SizedBox(height: 20),
          _buildRestoreExecutionControls(theme, isDark),
        ],

        if (_lastRestoreResult != null) ...[
          const SizedBox(height: 20),
          _buildRestoreOutcomeBanner(theme, isDark),
        ],
      ],
    );
  }

  Widget _buildInspectionResultCard(ThemeData theme, bool isDark) {
    final res = _inspectionResult!;
    if (!res.isSuccess) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                res.errorMessage ?? 'Failed to decrypt backup.',
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    final meta = res.metadata!;
    final dateStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(meta.createdAt);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.green.withOpacity(0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.verified_user_rounded, color: Colors.green, size: 22),
                SizedBox(width: 8),
                Text(
                  'Valid Snapshot Decrypted & Verified',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.green),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Created At:', dateStr),
            _buildDetailRow('Export Scope:', meta.scope.label),
            _buildDetailRow('Platform:', meta.platform),
            _buildDetailRow('Database Version:', 'v${meta.databaseVersion}'),
            _buildDetailRow('Total Records:', '${meta.totalRecords} across ${meta.totalTables} tables'),
            _buildDetailRow('Preferences:', '${meta.totalPreferences} keys'),
            if (meta.hint != null) _buildDetailRow('Password Hint:', meta.hint!),
            const Divider(height: 20),
            const Text(
              'TABLE ROW BREAKDOWN',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: meta.tableRecordCounts.entries.map((e) {
                return Chip(
                  label: Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 11)),
                  backgroundColor: theme.dividerColor.withOpacity(0.1),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestoreExecutionControls(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'RESTORE STRATEGY',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        RadioListTile<RestoreStrategy>(
          value: RestoreStrategy.replace,
          groupValue: _restoreStrategy,
          title: const Text('Clean Replace (Recommended)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          subtitle: const Text('Wipes existing tables and restores backup exactly as exported.', style: TextStyle(fontSize: 11)),
          onChanged: (v) => setState(() => _restoreStrategy = v!),
        ),
        RadioListTile<RestoreStrategy>(
          value: RestoreStrategy.merge,
          groupValue: _restoreStrategy,
          title: const Text('Merge & Upsert', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          subtitle: const Text('Preserves existing records and overwrites matches by primary key ID.', style: TextStyle(fontSize: 11)),
          onChanged: (v) => setState(() => _restoreStrategy = v!),
        ),

        const SizedBox(height: 6),
        CheckboxListTile(
          value: _createSafetyRollback,
          title: const Text('Generate Safety Rollback Snapshot', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: const Text('Creates emergency snapshot before touching active database.', style: TextStyle(fontSize: 11)),
          onChanged: (v) => setState(() => _createSafetyRollback = v ?? true),
        ),

        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isRestoring ? null : _executeRestore,
            style: ElevatedButton.styleFrom(
              backgroundColor: _restoreStrategy == RestoreStrategy.replace ? Colors.deepOrange : Colors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: _isRestoring
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.restore_page_rounded),
            label: Text(
              _isRestoring ? 'Restoring Database...' : 'Restore Database & Preferences Now',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRestoreOutcomeBanner(ThemeData theme, bool isDark) {
    final res = _lastRestoreResult!;
    if (res.isSuccess) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Restore Completed Successfully!', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
              ],
            ),
            const SizedBox(height: 6),
            Text('• Restored: ${res.totalRestoredRecords} rows into SQLite tables in ${res.durationMs}ms'),
            Text('• Restored: ${res.restoredPreferencesCount} preferences'),
            if (res.safetySnapshotPath != null)
              Text('• Safety Snapshot: ${res.safetySnapshotPath!.split(Platform.pathSeparator).last}', style: const TextStyle(fontSize: 11)),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.red),
        ),
        child: Text('Restore failed: ${res.errorMessage}', style: const TextStyle(color: Colors.red)),
      );
    }
  }

  // --- TAB 3: LOCAL SNAPSHOTS ---
  Widget _buildSnapshotsTab(ThemeData theme, bool isDark) {
    if (_isLoadingSnapshots) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_localSnapshots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 54, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 12),
            const Text('No Local Snapshots Found', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            const Text('Created backups and safety rollbacks will appear here.', style: TextStyle(color: Colors.grey, fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _localSnapshots.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, index) {
        final item = _localSnapshots[index];
        final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(item.createdAt);

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: item.isAutoSafety ? Colors.orange.withOpacity(0.4) : theme.dividerColor.withOpacity(0.2),
            ),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: item.isAutoSafety ? Colors.orange.withOpacity(0.15) : Colors.teal.withOpacity(0.15),
              child: Icon(
                item.isAutoSafety ? Icons.security_update_warning_rounded : Icons.lock_clock,
                color: item.isAutoSafety ? Colors.orange.shade800 : Colors.teal,
                size: 20,
              ),
            ),
            title: Text(
              item.fileName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$dateStr • ${item.formattedSize}'),
                if (item.isAutoSafety)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Pre-Restore Rollback Snapshot', style: TextStyle(fontSize: 10, color: Colors.orange)),
                  ),
                if (item.hint != null)
                  Text('Hint: ${item.hint}', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (val) async {
                if (val == 'restore') {
                  _loadSnapshotIntoRestore(item);
                } else if (val == 'delete') {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Delete Snapshot?'),
                      content: Text('Delete "${item.fileName}" from device storage?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await _backupService.deleteSnapshot(item.filePath);
                    _loadSnapshots();
                    _showSnackbar('Snapshot deleted.');
                  }
                }
              },
              itemBuilder: (c) => [
                const PopupMenuItem(
                  value: 'restore',
                  child: Row(
                    children: [
                      Icon(Icons.settings_backup_restore, size: 18),
                      SizedBox(width: 8),
                      Text('Restore this file'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete snapshot', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
