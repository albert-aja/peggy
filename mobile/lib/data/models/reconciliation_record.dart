import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum ReconciliationStatus {
  matched,
  resolvedTransaction,
  resolvedAdjustment,
  resolvedOpeningBalance,
  verified,
}

class ReconciliationRecord {
  final String id;
  final String pocketId;
  final String userId;
  final double actualBalance;
  final double recordedBalance;
  final double discrepancy; // actualBalance - recordedBalance
  final ReconciliationStatus status;
  final String? resolutionDetails;
  final DateTime reconciledAt;
  final DateTime createdAt;

  const ReconciliationRecord({
    required this.id,
    required this.pocketId,
    required this.userId,
    required this.actualBalance,
    required this.recordedBalance,
    required this.discrepancy,
    required this.status,
    this.resolutionDetails,
    required this.reconciledAt,
    required this.createdAt,
  });

  bool get isBalanced => discrepancy.abs() < 0.01;

  String get formattedDiscrepancy {
    final formatter = NumberFormat('#,###');
    if (isBalanced) return 'Rp 0';
    final sign = discrepancy > 0 ? '+' : '-';
    return '$sign Rp ${formatter.format(discrepancy.abs())}';
  }

  String get statusTitle {
    switch (status) {
      case ReconciliationStatus.matched:
        return 'Balanced (Match)';
      case ReconciliationStatus.resolvedTransaction:
        return 'Missed Transaction Logged';
      case ReconciliationStatus.resolvedAdjustment:
        return 'Adjustment Entry Created';
      case ReconciliationStatus.resolvedOpeningBalance:
        return 'Opening Balance Corrected';
      case ReconciliationStatus.verified:
        return 'Manually Verified';
    }
  }

  Color get statusColor {
    switch (status) {
      case ReconciliationStatus.matched:
        return Colors.green;
      case ReconciliationStatus.resolvedTransaction:
        return Colors.blue;
      case ReconciliationStatus.resolvedAdjustment:
        return Colors.orange;
      case ReconciliationStatus.resolvedOpeningBalance:
        return Colors.purple;
      case ReconciliationStatus.verified:
        return Colors.teal;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case ReconciliationStatus.matched:
        return Icons.check_circle_outline;
      case ReconciliationStatus.resolvedTransaction:
        return Icons.add_circle_outline;
      case ReconciliationStatus.resolvedAdjustment:
        return Icons.auto_fix_high;
      case ReconciliationStatus.resolvedOpeningBalance:
        return Icons.edit_note;
      case ReconciliationStatus.verified:
        return Icons.verified_outlined;
    }
  }

  factory ReconciliationRecord.fromMap(Map<String, dynamic> map) {
    return ReconciliationRecord(
      id: map['id']?.toString() ?? '',
      pocketId: map['pocket_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      actualBalance: (map['actual_balance'] as num?)?.toDouble() ?? 0.0,
      recordedBalance: (map['recorded_balance'] as num?)?.toDouble() ?? 0.0,
      discrepancy: (map['discrepancy'] as num?)?.toDouble() ?? 0.0,
      status: _statusFromString(map['status'] as String? ?? 'matched'),
      resolutionDetails: map['resolution_details'] as String?,
      reconciledAt: map['reconciled_at'] != null
          ? DateTime.tryParse(map['reconciled_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'pocket_id': pocketId,
    'user_id': userId,
    'actual_balance': actualBalance,
    'recorded_balance': recordedBalance,
    'discrepancy': discrepancy,
    'status': status.name,
    'resolution_details': resolutionDetails,
    'reconciled_at': reconciledAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  factory ReconciliationRecord.fromJson(Map<String, dynamic> json) => ReconciliationRecord.fromMap(json);
  Map<String, dynamic> toJson() => toMap();

  static ReconciliationStatus _statusFromString(String s) {
    switch (s.toLowerCase()) {
      case 'resolvedtransaction':
      case 'resolved_transaction':
        return ReconciliationStatus.resolvedTransaction;
      case 'resolvedadjustment':
      case 'resolved_adjustment':
        return ReconciliationStatus.resolvedAdjustment;
      case 'resolvedopeningbalance':
      case 'resolved_opening_balance':
        return ReconciliationStatus.resolvedOpeningBalance;
      case 'verified':
        return ReconciliationStatus.verified;
      default:
        return ReconciliationStatus.matched;
    }
  }

  ReconciliationRecord copyWith({
    String? id,
    String? pocketId,
    String? userId,
    double? actualBalance,
    double? recordedBalance,
    double? discrepancy,
    ReconciliationStatus? status,
    String? resolutionDetails,
    DateTime? reconciledAt,
    DateTime? createdAt,
  }) {
    return ReconciliationRecord(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      userId: userId ?? this.userId,
      actualBalance: actualBalance ?? this.actualBalance,
      recordedBalance: recordedBalance ?? this.recordedBalance,
      discrepancy: discrepancy ?? this.discrepancy,
      status: status ?? this.status,
      resolutionDetails: resolutionDetails ?? this.resolutionDetails,
      reconciledAt: reconciledAt ?? this.reconciledAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
