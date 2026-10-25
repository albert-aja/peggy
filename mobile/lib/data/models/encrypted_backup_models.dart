import 'dart:convert';

/// Scope of what is captured in the encrypted backup
enum BackupScope {
  full,
  databaseOnly,
  preferencesOnly,
}

extension BackupScopeExtension on BackupScope {
  String get label {
    switch (this) {
      case BackupScope.full:
        return 'Full Backup (SQLite DB & User Preferences)';
      case BackupScope.databaseOnly:
        return 'Database Only (Transactions, Pockets, Goals)';
      case BackupScope.preferencesOnly:
        return 'Preferences Only (Settings, Themes, Config)';
    }
  }

  String get badge {
    switch (this) {
      case BackupScope.full:
        return 'FULL';
      case BackupScope.databaseOnly:
        return 'DB ONLY';
      case BackupScope.preferencesOnly:
        return 'PREFS ONLY';
    }
  }
}

/// Strategy for restoring data into the active application
enum RestoreStrategy {
  replace,
  merge,
}

extension RestoreStrategyExtension on RestoreStrategy {
  String get label {
    switch (this) {
      case RestoreStrategy.replace:
        return 'Clean Replace (Wipe active data & replace with backup)';
      case RestoreStrategy.merge:
        return 'Merge & Upsert (Preserve new local items, overwrite matching IDs)';
    }
  }

  String get shortName {
    switch (this) {
      case RestoreStrategy.replace:
        return 'Replace';
      case RestoreStrategy.merge:
        return 'Merge';
    }
  }
}

/// Unencrypted & encrypted metadata embedded in the backup
class BackupMetadata {
  final String backupVersion;
  final String appVersion;
  final int databaseVersion;
  final DateTime createdAt;
  final BackupScope scope;
  final String platform;
  final int totalTables;
  final int totalRecords;
  final int totalPreferences;
  final Map<String, int> tableRecordCounts;
  final String? sha256Checksum;
  final String? hint;

  const BackupMetadata({
    required this.backupVersion,
    required this.appVersion,
    required this.databaseVersion,
    required this.createdAt,
    required this.scope,
    required this.platform,
    required this.totalTables,
    required this.totalRecords,
    required this.totalPreferences,
    required this.tableRecordCounts,
    this.sha256Checksum,
    this.hint,
  });

  Map<String, dynamic> toJson() => {
        'backup_version': backupVersion,
        'app_version': appVersion,
        'database_version': databaseVersion,
        'created_at': createdAt.toIso8601String(),
        'scope': scope.name,
        'platform': platform,
        'total_tables': totalTables,
        'total_records': totalRecords,
        'total_preferences': totalPreferences,
        'table_record_counts': tableRecordCounts,
        'sha256_checksum': sha256Checksum,
        'hint': hint,
      };

  factory BackupMetadata.fromJson(Map<String, dynamic> json) {
    return BackupMetadata(
      backupVersion: json['backup_version'] as String? ?? '1.0.0',
      appVersion: json['app_version'] as String? ?? '1.0.0',
      databaseVersion: (json['database_version'] as num?)?.toInt() ?? 13,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      scope: BackupScope.values.firstWhere(
        (s) => s.name == json['scope'],
        orElse: () => BackupScope.full,
      ),
      platform: json['platform'] as String? ?? 'Flutter',
      totalTables: (json['total_tables'] as num?)?.toInt() ?? 0,
      totalRecords: (json['total_records'] as num?)?.toInt() ?? 0,
      totalPreferences: (json['total_preferences'] as num?)?.toInt() ?? 0,
      tableRecordCounts: (json['table_record_counts'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          {},
      sha256Checksum: json['sha256_checksum'] as String?,
      hint: json['hint'] as String?,
    );
  }
}

/// Representation of the inner decrypted payload
class BackupPayload {
  final BackupMetadata metadata;
  final Map<String, List<Map<String, dynamic>>> tables;
  final Map<String, dynamic> preferences;

  const BackupPayload({
    required this.metadata,
    required this.tables,
    required this.preferences,
  });

  Map<String, dynamic> toJson() => {
        'metadata': metadata.toJson(),
        'tables': tables,
        'preferences': preferences,
      };

  factory BackupPayload.fromJson(Map<String, dynamic> json) {
    final metaJson = json['metadata'] as Map<String, dynamic>? ?? {};
    final rawTables = json['tables'] as Map<String, dynamic>? ?? {};
    final tablesMap = <String, List<Map<String, dynamic>>>{};

    rawTables.forEach((key, value) {
      if (value is List) {
        tablesMap[key] = value.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    });

    final prefsMap = Map<String, dynamic>.from(json['preferences'] as Map? ?? {});

    return BackupPayload(
      metadata: BackupMetadata.fromJson(metaJson),
      tables: tablesMap,
      preferences: prefsMap,
    );
  }
}

/// Inspection result of a backup without modifying existing state
class BackupInspectionResult {
  final bool isPassphraseValid;
  final BackupMetadata? metadata;
  final Map<String, dynamic> headerInfo;
  final int totalBytes;
  final String? errorMessage;

  const BackupInspectionResult({
    required this.isPassphraseValid,
    this.metadata,
    required this.headerInfo,
    required this.totalBytes,
    this.errorMessage,
  });

  bool get isSuccess => isPassphraseValid && metadata != null && errorMessage == null;

  String? get hint => headerInfo['hint'] as String?;
  String get cipher => headerInfo['cipher'] as String? ?? 'AES-256-CBC';
  String get kdf => headerInfo['kdf'] as String? ?? 'PBKDF2-HMAC-SHA256';
  int get iterations => (headerInfo['iterations'] as num?)?.toInt() ?? 10000;
}

/// Result returned after executing a restore
class RestoreResult {
  final bool isSuccess;
  final RestoreStrategy strategy;
  final Map<String, int> restoredTableCounts;
  final int totalRestoredRecords;
  final int restoredPreferencesCount;
  final String? safetySnapshotPath;
  final int durationMs;
  final String? errorMessage;

  const RestoreResult({
    required this.isSuccess,
    required this.strategy,
    required this.restoredTableCounts,
    required this.totalRestoredRecords,
    required this.restoredPreferencesCount,
    this.safetySnapshotPath,
    required this.durationMs,
    this.errorMessage,
  });
}

/// Information about a local snapshot file stored on device
class LocalBackupSnapshotItem {
  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final DateTime createdAt;
  final bool isAutoSafety;
  final String? hint;
  final Map<String, dynamic>? unencryptedMeta;

  const LocalBackupSnapshotItem({
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    required this.createdAt,
    required this.isAutoSafety,
    this.hint,
    this.unencryptedMeta,
  });

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
