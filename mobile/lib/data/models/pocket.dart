import 'package:intl/intl.dart';

enum PocketType { cash, bank, ewallet }

class Pocket {
  final String id;
  final String name;
  final PocketType type;
  final double balance;
  final String currency;
  final String? institutionId;
  final bool isShared;
  final int memberCount;

  const Pocket({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.currency = 'IDR',
    this.institutionId,
    this.isShared = false,
    this.memberCount = 1,
  });

  factory Pocket.fromJson(Map<String, dynamic> json) {
    return Pocket(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      type: _typeFromString(json['type'] as String? ?? 'cash'),
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'IDR',
      institutionId:
          json['institution_id']?.toString() ??
          json['institutionId']?.toString(),
      isShared:
          (json['is_shared'] as bool?) ?? (json['isShared'] as bool?) ?? false,
      memberCount:
          (json['member_count'] as num?)?.toInt() ??
          (json['memberCount'] as num?)?.toInt() ??
          1,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'balance': balance,
    'currency': currency,
    if (institutionId != null) 'institution_id': institutionId,
    'is_shared': isShared,
    'member_count': memberCount,
  };

  factory Pocket.fromMap(Map<String, dynamic> map) {
    return Pocket(
      id: map['id']?.toString() ?? '',
      name: map['name'] as String? ?? '',
      type: _typeFromString(map['type'] as String? ?? 'cash'),
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency'] as String? ?? 'IDR',
      institutionId: map['institution_id']?.toString(),
      isShared: (map['is_shared'] == 1 || map['is_shared'] == true),
      memberCount: (map['member_count'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toMap({
    String userId = '',
    int version = 1,
    String syncStatus = 'synced',
    int isDeleted = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => {
    'id': id,
    'user_id': userId,
    'name': name,
    'type': type.name,
    'balance': balance,
    'currency': currency,
    'institution_id': institutionId,
    'is_shared': isShared ? 1 : 0,
    'member_count': memberCount,
    'version': version,
    'sync_status': syncStatus,
    'is_deleted': isDeleted,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
  };

  Pocket copyWith({
    String? id,
    String? name,
    PocketType? type,
    double? balance,
    String? currency,
    String? institutionId,
    bool? isShared,
    int? memberCount,
  }) {
    return Pocket(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      institutionId: institutionId ?? this.institutionId,
      isShared: isShared ?? this.isShared,
      memberCount: memberCount ?? this.memberCount,
    );
  }

  String get currencySymbol {
    switch (currency.toUpperCase()) {
      case 'USD':
        return '\$';
      case 'SGD':
        return 'S\$';
      case 'MYR':
        return 'RM';
      case 'EUR':
        return '€';
      case 'JPY':
        return '¥';
      default:
        return 'Rp';
    }
  }

  String get formattedBalance {
    final formatter = NumberFormat('#,###');
    return '$currencySymbol ${formatter.format(balance)}';
  }

  static PocketType _typeFromString(String s) {
    switch (s.toLowerCase()) {
      case 'bank':
        return PocketType.bank;
      case 'ewallet':
        return PocketType.ewallet;
      default:
        return PocketType.cash;
    }
  }
}

/// A point-in-time server decision, never restored from the pocket cache.
class PocketEntryEligibility {
  final bool eligible;
  final String? roleId;
  final String? roleName;
  final String? capability;
  final bool capabilityGranted;
  final List<String> allowedTransactionTypes;
  final String? reason;
  final Pocket? pocket;

  const PocketEntryEligibility({
    required this.eligible,
    this.roleId,
    this.roleName,
    this.capability,
    required this.capabilityGranted,
    required this.allowedTransactionTypes,
    this.reason,
    this.pocket,
  });

  factory PocketEntryEligibility.fromJson(Map<String, dynamic> json) =>
      PocketEntryEligibility(
        eligible: json['eligible'] == true,
        roleId: json['roleId']?.toString(),
        roleName: json['roleName'] as String?,
        capability: json['capability'] as String?,
        capabilityGranted: json['capabilityGranted'] == true,
        allowedTransactionTypes:
            (json['allowedTransactionTypes'] as List<dynamic>? ?? [])
                .whereType<String>()
                .toList(),
        reason: json['reason'] as String?,
        pocket: json['pocket'] is Map<String, dynamic>
            ? Pocket.fromJson(json['pocket'] as Map<String, dynamic>)
            : null,
      );

  bool permits({
    required String pocketId,
    required String transactionType,
    required String currency,
  }) =>
      eligible &&
      capabilityGranted &&
      capability == 'transactions:write' &&
      allowedTransactionTypes.contains(transactionType) &&
      pocket?.id == pocketId &&
      pocket?.currency == currency;
}
