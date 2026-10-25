import 'dart:convert';
import 'package:flutter/material.dart';

/// Pre-configured Indonesian and International Bank Presets
class BankPreset {
  final String id;
  final String name;
  final String shortCode;
  final Color primaryColor;
  final Color secondaryColor;
  final String defaultFormat; // 'DDMMYYYY', 'DDMMYY', 'CUSTOM'
  final String hint;

  const BankPreset({
    required this.id,
    required this.name,
    required this.shortCode,
    required this.primaryColor,
    required this.secondaryColor,
    required this.defaultFormat,
    required this.hint,
  });

  static const List<BankPreset> presets = [
    BankPreset(
      id: 'bca',
      name: 'Bank Central Asia (BCA)',
      shortCode: 'BCA',
      primaryColor: Color(0xFF005BAC),
      secondaryColor: Color(0xFFE8F1FA),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 24051995',
    ),
    BankPreset(
      id: 'mandiri',
      name: 'Bank Mandiri (Livin\')',
      shortCode: 'MDR',
      primaryColor: Color(0xFF003D79),
      secondaryColor: Color(0xFFE5EEF6),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 15081992',
    ),
    BankPreset(
      id: 'bri',
      name: 'Bank BRI (BRImo)',
      shortCode: 'BRI',
      primaryColor: Color(0xFF00529C),
      secondaryColor: Color(0xFFE6EFF7),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 01011990',
    ),
    BankPreset(
      id: 'bni',
      name: 'Bank BNI',
      shortCode: 'BNI',
      primaryColor: Color(0xFF006677),
      secondaryColor: Color(0xFFE0F2F1),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 17081988',
    ),
    BankPreset(
      id: 'cimb',
      name: 'CIMB Niaga (OCTO)',
      shortCode: 'CIMB',
      primaryColor: Color(0xFF7D0000),
      secondaryColor: Color(0xFFFBEAEA),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 12101994',
    ),
    BankPreset(
      id: 'permata',
      name: 'Permata Bank',
      shortCode: 'PMT',
      primaryColor: Color(0xFF00824B),
      secondaryColor: Color(0xFFE6F4ED),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 05031996',
    ),
    BankPreset(
      id: 'jenius',
      name: 'Jenius (BTPN)',
      shortCode: 'JNS',
      primaryColor: Color(0xFFF37021),
      secondaryColor: Color(0xFFFEEFE8),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 30091993',
    ),
    BankPreset(
      id: 'danamon',
      name: 'Bank Danamon',
      shortCode: 'DNM',
      primaryColor: Color(0xFFFF7900),
      secondaryColor: Color(0xFFFFF2E5),
      defaultFormat: 'DDMMYYYY',
      hint: 'Tanggal Lahir (DDMMYYYY), cth: 18041991',
    ),
    BankPreset(
      id: 'custom',
      name: 'Other / Custom Bank',
      shortCode: 'BNK',
      primaryColor: Color(0xFF4A5568),
      secondaryColor: Color(0xFFEDF2F7),
      defaultFormat: 'DDMMYYYY',
      hint: 'Custom Passcode or Date of Birth',
    ),
  ];

  static BankPreset findById(String id) {
    return presets.firstWhere(
      (p) => p.id.toLowerCase() == id.toLowerCase(),
      orElse: () => presets.last,
    );
  }

  static BankPreset findByBankName(String name) {
    final lower = name.toLowerCase();
    return presets.firstWhere(
      (p) => lower.contains(p.id) || lower.contains(p.shortCode.toLowerCase()) || p.name.toLowerCase().contains(lower),
      orElse: () => presets.last,
    );
  }
}

/// A stored banking PDF passcode entry in the secure keychain
class PdfPasscodeEntry {
  final String id;
  final String bankId;
  final String bankName;
  final String label;
  final String formatHint; // 'DDMMYYYY', 'DDMMYY', 'CUSTOM'
  final bool isDefault;
  final int useCount;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  final String? passcode; // Loaded in-memory from flutter_secure_storage

  const PdfPasscodeEntry({
    required this.id,
    required this.bankId,
    required this.bankName,
    required this.label,
    this.formatHint = 'DDMMYYYY',
    this.isDefault = false,
    this.useCount = 0,
    required this.createdAt,
    this.lastUsedAt,
    this.passcode,
  });

  /// Visual masked representation for secure UI display
  String get maskedPasscode {
    if (passcode == null || passcode!.isEmpty) {
      return '••••••••';
    }
    if (formatHint == 'DDMMYYYY' && passcode!.length == 8) {
      return '••/••/••••';
    }
    if (formatHint == 'DDMMYY' && passcode!.length == 6) {
      return '••/••/••';
    }
    return '•' * passcode!.length;
  }

  /// Formatted date of birth string if applicable (DD/MM/YYYY)
  String? get formattedDob {
    if (passcode != null && passcode!.length == 8 && RegExp(r'^\d{8}$').hasMatch(passcode!)) {
      final day = passcode!.substring(0, 2);
      final month = passcode!.substring(2, 4);
      final year = passcode!.substring(4, 8);
      return '$day/$month/$year';
    }
    return null;
  }

  BankPreset get preset => BankPreset.findById(bankId);

  PdfPasscodeEntry copyWith({
    String? id,
    String? bankId,
    String? bankName,
    String? label,
    String? formatHint,
    bool? isDefault,
    int? useCount,
    DateTime? createdAt,
    DateTime? lastUsedAt,
    String? passcode,
  }) {
    return PdfPasscodeEntry(
      id: id ?? this.id,
      bankId: bankId ?? this.bankId,
      bankName: bankName ?? this.bankName,
      label: label ?? this.label,
      formatHint: formatHint ?? this.formatHint,
      isDefault: isDefault ?? this.isDefault,
      useCount: useCount ?? this.useCount,
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      passcode: passcode ?? this.passcode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bankId': bankId,
      'bankName': bankName,
      'label': label,
      'formatHint': formatHint,
      'isDefault': isDefault,
      'useCount': useCount,
      'createdAt': createdAt.toIso8601String(),
      'lastUsedAt': lastUsedAt?.toIso8601String(),
    };
  }

  factory PdfPasscodeEntry.fromMap(Map<String, dynamic> map, {String? passcode}) {
    return PdfPasscodeEntry(
      id: map['id'] as String,
      bankId: map['bankId'] as String? ?? 'custom',
      bankName: map['bankName'] as String? ?? 'Bank',
      label: map['label'] as String? ?? 'Bank Passcode',
      formatHint: map['formatHint'] as String? ?? 'DDMMYYYY',
      isDefault: map['isDefault'] as bool? ?? false,
      useCount: map['useCount'] as int? ?? 0,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      lastUsedAt: map['lastUsedAt'] != null ? DateTime.tryParse(map['lastUsedAt'] as String) : null,
      passcode: passcode,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory PdfPasscodeEntry.fromJson(String source, {String? passcode}) {
    return PdfPasscodeEntry.fromMap(jsonDecode(source) as Map<String, dynamic>, passcode: passcode);
  }
}
