import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/data/models/pdf_passcode_entry.dart';

/// Secure on-device hardware-backed keychain service for banking PDF passcodes.
/// Leverages flutter_secure_storage (Android Keystore / iOS Keychain) to protect
/// user date-of-birth or custom passwords used to decrypt e-statements.
class EStatementPasscodeKeychainService {
  static final EStatementPasscodeKeychainService _instance =
      EStatementPasscodeKeychainService._internal();

  factory EStatementPasscodeKeychainService({FlutterSecureStorage? storage}) {
    if (storage != null) {
      return EStatementPasscodeKeychainService._withStorage(storage);
    }
    return _instance;
  }

  final FlutterSecureStorage _storage;

  EStatementPasscodeKeychainService._internal()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
        );

  EStatementPasscodeKeychainService._withStorage(this._storage);

  static const String keyIndex = 'peggy_pdf_passcodes_meta_index_v1';
  static const String secretPrefix = 'peggy_pdf_passcode_secret_';

  // In-memory cache for ultra-responsive 1-tap lookups
  List<PdfPasscodeEntry>? _memoryCache;

  /// Retrieves all saved banking PDF passcodes with their decrypted secrets
  Future<List<PdfPasscodeEntry>> getAllPasscodes({bool forceRefresh = false}) async {
    if (_memoryCache != null && !forceRefresh) {
      return List.unmodifiable(_memoryCache!);
    }

    try {
      final indexJson = await _storage.read(key: keyIndex);
      if (indexJson == null || indexJson.isEmpty) {
        _memoryCache = [];
        return [];
      }

      final List<dynamic> decodedList = jsonDecode(indexJson) as List<dynamic>;
      final List<PdfPasscodeEntry> entries = [];

      for (final item in decodedList) {
        final meta = PdfPasscodeEntry.fromMap(item as Map<String, dynamic>);
        // Read raw secret from secure storage
        final secret = await _storage.read(key: '$secretPrefix${meta.id}');
        entries.add(meta.copyWith(passcode: secret));
      }

      // Sort: Default first, then by lastUsedAt (descending), then by createdAt (descending)
      entries.sort((a, b) {
        if (a.isDefault && !b.isDefault) return -1;
        if (!a.isDefault && b.isDefault) return 1;
        if (a.lastUsedAt != null && b.lastUsedAt != null) {
          return b.lastUsedAt!.compareTo(a.lastUsedAt!);
        }
        if (a.lastUsedAt != null) return -1;
        if (b.lastUsedAt != null) return 1;
        return b.createdAt.compareTo(a.createdAt);
      });

      _memoryCache = entries;
      return List.unmodifiable(entries);
    } catch (_) {
      _memoryCache = [];
      return [];
    }
  }

  /// Retrieves a specific passcode entry by ID
  Future<PdfPasscodeEntry?> getPasscode(String id) async {
    final list = await getAllPasscodes();
    try {
      return list.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Retrieves the decrypted raw secret for a specific passcode ID
  Future<String?> getPasscodeSecret(String id) async {
    try {
      return await _storage.read(key: '$secretPrefix$id');
    } catch (_) {
      return null;
    }
  }

  /// Saves a new banking PDF passcode into hardware-backed secure storage
  Future<PdfPasscodeEntry> savePasscode({
    required String bankId,
    required String bankName,
    required String label,
    required String passcode,
    String formatHint = 'DDMMYYYY',
    bool isDefault = false,
  }) async {
    final id = const Uuid().v4();
    final cleanPasscode = passcode.trim();

    // If this entry is set as default, clear default status from other entries
    final currentEntries = (await getAllPasscodes(forceRefresh: true)).toList();
    List<PdfPasscodeEntry> updatedList = [];

    if (isDefault) {
      updatedList = currentEntries.map((e) => e.copyWith(isDefault: false)).toList();
    } else {
      updatedList = currentEntries;
    }

    final newEntry = PdfPasscodeEntry(
      id: id,
      bankId: bankId.toLowerCase().trim(),
      bankName: bankName.trim(),
      label: label.trim(),
      formatHint: formatHint,
      isDefault: isDefault || updatedList.isEmpty, // first entry is default by default
      useCount: 0,
      createdAt: DateTime.now(),
      lastUsedAt: null,
      passcode: cleanPasscode,
    );

    // Save secret to individual secure key
    await _storage.write(key: '$secretPrefix$id', value: cleanPasscode);

    // Update metadata index
    updatedList.add(newEntry);
    await _saveIndex(updatedList);

    _memoryCache = updatedList;
    return newEntry;
  }

  /// Updates an existing passcode entry and optionally its raw secret
  Future<void> updatePasscode(
    PdfPasscodeEntry updatedEntry, {
    String? newPasscode,
  }) async {
    final currentEntries = (await getAllPasscodes(forceRefresh: true)).toList();
    final index = currentEntries.indexWhere((e) => e.id == updatedEntry.id);
    if (index == -1) return;

    if (newPasscode != null && newPasscode.trim().isNotEmpty) {
      await _storage.write(
        key: '$secretPrefix${updatedEntry.id}',
        value: newPasscode.trim(),
      );
    }

    List<PdfPasscodeEntry> list = [];
    if (updatedEntry.isDefault) {
      list = currentEntries.map((e) => e.copyWith(isDefault: false)).toList();
    } else {
      list = currentEntries;
    }

    list[index] = updatedEntry.copyWith(
      passcode: newPasscode?.trim() ?? currentEntries[index].passcode,
    );

    await _saveIndex(list);
    _memoryCache = list;
  }

  /// Deletes a passcode entry and purges its secret from hardware keystore
  Future<void> deletePasscode(String id) async {
    final currentEntries = (await getAllPasscodes(forceRefresh: true)).toList();
    currentEntries.removeWhere((e) => e.id == id);

    // Purge secret
    await _storage.delete(key: '$secretPrefix$id');

    // If deleted entry was default and other entries remain, promote the first one
    if (currentEntries.isNotEmpty && !currentEntries.any((e) => e.isDefault)) {
      currentEntries[0] = currentEntries[0].copyWith(isDefault: true);
    }

    await _saveIndex(currentEntries);
    _memoryCache = currentEntries;
  }

  /// Sets a passcode as the system default 1-tap unlock candidate
  Future<void> setDefault(String id) async {
    final currentEntries = (await getAllPasscodes(forceRefresh: true)).toList();
    final list = currentEntries.map((e) {
      return e.copyWith(isDefault: e.id == id);
    }).toList();

    await _saveIndex(list);
    _memoryCache = list;
  }

  /// Increments use count and updates lastUsedAt timestamp on successful unlock
  Future<void> recordUse(String id) async {
    final currentEntries = (await getAllPasscodes()).toList();
    final index = currentEntries.indexWhere((e) => e.id == id);
    if (index == -1) return;

    final entry = currentEntries[index];
    currentEntries[index] = entry.copyWith(
      useCount: entry.useCount + 1,
      lastUsedAt: DateTime.now(),
    );

    await _saveIndex(currentEntries);
    _memoryCache = currentEntries;
  }

  /// Returns prioritized passcodes matching the given bank hint
  /// (Exact bank matches first, followed by default, followed by others)
  Future<List<PdfPasscodeEntry>> getMatchingPasscodesForBank(String? bankHint) async {
    final all = await getAllPasscodes();
    if (all.isEmpty) return [];

    if (bankHint == null || bankHint.trim().isEmpty) {
      return all;
    }

    final lowerHint = bankHint.toLowerCase().trim();
    final matchingBank = <PdfPasscodeEntry>[];
    final defaultOthers = <PdfPasscodeEntry>[];
    final remainingOthers = <PdfPasscodeEntry>[];

    for (final entry in all) {
      final matches = entry.bankId.toLowerCase() == lowerHint ||
          lowerHint.contains(entry.bankId.toLowerCase()) ||
          entry.bankName.toLowerCase().contains(lowerHint) ||
          lowerHint.contains(entry.bankName.toLowerCase()) ||
          entry.preset.shortCode.toLowerCase() == lowerHint;

      if (matches) {
        matchingBank.add(entry);
      } else if (entry.isDefault) {
        defaultOthers.add(entry);
      } else {
        remainingOthers.add(entry);
      }
    }

    return [...matchingBank, ...defaultOthers, ...remainingOthers];
  }

  // ========================================================
  // DATE OF BIRTH & FORMAT HELPERS
  // ========================================================

  /// Validates standard Indonesian Bank DDMMYYYY format (8 numeric digits)
  static bool isValidDob(String text) {
    final clean = text.replaceAll(RegExp(r'[\s/-]'), '');
    if (clean.length != 8 || !RegExp(r'^\d{8}$').hasMatch(clean)) {
      return false;
    }

    final day = int.tryParse(clean.substring(0, 2)) ?? 0;
    final month = int.tryParse(clean.substring(2, 4)) ?? 0;
    final year = int.tryParse(clean.substring(4, 8)) ?? 0;

    if (month < 1 || month > 12) return false;
    if (day < 1 || day > 31) return false;
    final currentYear = DateTime.now().year;
    if (year < 1920 || year > currentYear) return false;

    // Check specific days in month
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return day <= daysInMonth;
  }

  /// Formats a DateTime into standard banking DDMMYYYY passcode
  static String formatAsDob(DateTime date) {
    return DateFormat('ddMMyyyy').format(date);
  }

  /// Parses a DDMMYYYY string into a DateTime
  static DateTime? parseDob(String text) {
    final clean = text.replaceAll(RegExp(r'[\s/-]'), '');
    if (!isValidDob(clean)) return null;

    final day = int.parse(clean.substring(0, 2));
    final month = int.parse(clean.substring(2, 4));
    final year = int.parse(clean.substring(4, 8));
    return DateTime(year, month, day);
  }

  Future<void> _saveIndex(List<PdfPasscodeEntry> entries) async {
    final listMaps = entries.map((e) => e.toMap()).toList();
    await _storage.write(key: keyIndex, value: jsonEncode(listMaps));
  }

  /// Clears in-memory cache (useful for test resets)
  void clearMemoryCache() {
    _memoryCache = null;
  }
}
