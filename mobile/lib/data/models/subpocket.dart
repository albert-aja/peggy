import 'package:intl/intl.dart';

/// The purpose category for a subpocket envelope or fund reservation.
enum SubpocketType {
  spending, // Flexible spending: food, groceries, dining, transport, shopping
  bill,     // Fixed / recurring bills: rent, electricity, wifi, debt, insurance (committed reservation)
  savings,  // Liquid savings, emergency reserves, rainy day fund
  goal,     // Specific milestone goals: travel, gadget, vehicle, down payment
  other,    // Miscellaneous
}

class Subpocket {
  final String id;
  final String pocketId;
  final String name;
  final double balance;
  final double targetAmount;
  final SubpocketType type;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Subpocket({
    required this.id,
    required this.pocketId,
    required this.name,
    this.balance = 0.0,
    this.targetAmount = 0.0,
    this.type = SubpocketType.spending,
    this.createdAt,
    this.updatedAt,
  });

  static SubpocketType _parseType(dynamic raw, String name) {
    if (raw != null) {
      final s = raw.toString().toLowerCase().trim();
      if (s.contains('bill') || s.contains('reservation') || s.contains('obligat') || s.contains('tagihan')) {
        return SubpocketType.bill;
      }
      if (s.contains('saving') || s.contains('tabungan')) {
        return SubpocketType.savings;
      }
      if (s.contains('goal') || s.contains('target')) {
        return SubpocketType.goal;
      }
      if (s.contains('spend')) {
        return SubpocketType.spending;
      }
      if (s.contains('other')) {
        return SubpocketType.other;
      }
    }
    // Smart heuristic if type wasn't explicitly saved in legacy data:
    final lowerName = name.toLowerCase();
    if (lowerName.contains('bill') ||
        lowerName.contains('rent') ||
        lowerName.contains('sewa') ||
        lowerName.contains('listrik') ||
        lowerName.contains('wifi') ||
        lowerName.contains('internet') ||
        lowerName.contains('tagihan') ||
        lowerName.contains('cicilan') ||
        lowerName.contains('debt') ||
        lowerName.contains('pbb') ||
        lowerName.contains('bpjs') ||
        lowerName.contains('reserve')) {
      return SubpocketType.bill;
    }
    if (lowerName.contains('saving') ||
        lowerName.contains('darurat') ||
        lowerName.contains('tabungan') ||
        lowerName.contains('emergency')) {
      return SubpocketType.savings;
    }
    if (lowerName.contains('goal') ||
        lowerName.contains('target') ||
        lowerName.contains('trip') ||
        lowerName.contains('liburan') ||
        lowerName.contains('travel') ||
        lowerName.contains('holiday') ||
        lowerName.contains('laptop') ||
        lowerName.contains('gadget') ||
        lowerName.contains('mobil') ||
        lowerName.contains('motor')) {
      return SubpocketType.goal;
    }
    return SubpocketType.spending;
  }

  factory Subpocket.fromJson(Map<String, dynamic> json) {
    final nameStr = json['name'] as String? ?? '';
    return Subpocket(
      id: json['id']?.toString() ?? '',
      pocketId: json['pocket_id']?.toString() ?? json['pocketId']?.toString() ?? '',
      name: nameStr,
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      targetAmount: (json['target_amount'] as num?)?.toDouble() ??
          (json['targetAmount'] as num?)?.toDouble() ??
          0.0,
      type: _parseType(json['type'], nameStr),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : (json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pocket_id': pocketId,
    'name': name,
    'balance': balance,
    'target_amount': targetAmount,
    'type': type.name,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
  };

  factory Subpocket.fromMap(Map<String, dynamic> map) {
    final nameStr = map['name'] as String? ?? '';
    return Subpocket(
      id: map['id']?.toString() ?? '',
      pocketId: map['pocket_id']?.toString() ?? '',
      name: nameStr,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      targetAmount: (map['target_amount'] as num?)?.toDouble() ?? 0.0,
      type: _parseType(map['type'], nameStr),
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'].toString()) : null,
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap({
    String syncStatus = 'synced',
    int version = 1,
    int isDeleted = 0,
  }) => {
    'id': id,
    'pocket_id': pocketId,
    'name': name,
    'balance': balance,
    'target_amount': targetAmount,
    'type': type.name,
    'sync_status': syncStatus,
    'version': version,
    'is_deleted': isDeleted,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
  };

  Subpocket copyWith({
    String? id,
    String? pocketId,
    String? name,
    double? balance,
    double? targetAmount,
    SubpocketType? type,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subpocket(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      targetAmount: targetAmount ?? this.targetAmount,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // --- Helpers for categorization and status ---

  bool get isReservation => type == SubpocketType.bill;
  bool get isSavingsOrGoal => type == SubpocketType.savings || type == SubpocketType.goal;
  bool get isFlexibleSpending => type == SubpocketType.spending || type == SubpocketType.other;

  String get typeLabel {
    switch (type) {
      case SubpocketType.bill:
        return 'Bill Reservation';
      case SubpocketType.savings:
        return 'Savings Reserve';
      case SubpocketType.goal:
        return 'Goal Target';
      case SubpocketType.spending:
        return 'Spending Envelope';
      case SubpocketType.other:
        return 'General Purpose';
    }
  }

  double get progress {
    if (targetAmount <= 0) return 0.0;
    return (balance / targetAmount).clamp(0.0, 1.0);
  }

  int get percentage => (progress * 100).round();

  String formattedBalance(String currencySymbol) {
    final formatter = NumberFormat('#,###');
    return '$currencySymbol ${formatter.format(balance)}';
  }

  String formattedTarget(String currencySymbol) {
    final formatter = NumberFormat('#,###');
    return '$currencySymbol ${formatter.format(targetAmount)}';
  }
}
