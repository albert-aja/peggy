import 'dart:convert';
import 'package:intl/intl.dart';

/// Calculation method for splitting the bill
enum SplitMethod {
  equal,
  itemized,
  shares,
  exact,
  percentage,
}

/// Distribution method for taxes, service charges, tips, and discounts
enum TaxDistributionMethod {
  proportional,
  equal,
}

/// Rounding strategy for individual shares
enum BillRoundingRule {
  none,
  nearest100,
  nearest500,
  nearest1000,
}

/// An individual dish, beverage, or expense item in a bill
class BillItem {
  final String id;
  final String name;
  final double price;
  final int quantity;
  final List<String> assignedParticipantIds;

  const BillItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.assignedParticipantIds = const [],
  });

  double get totalPrice => price * quantity;

  BillItem copyWith({
    String? id,
    String? name,
    double? price,
    int? quantity,
    List<String>? assignedParticipantIds,
  }) {
    return BillItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      assignedParticipantIds: assignedParticipantIds ?? this.assignedParticipantIds,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'quantity': quantity,
        'assignedParticipantIds': assignedParticipantIds,
      };

  factory BillItem.fromMap(Map<String, dynamic> map) {
    return BillItem(
      id: map['id'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      assignedParticipantIds: (map['assignedParticipantIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}

/// A dining / event participant
class BillParticipant {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final double paidUpfront;
  final double shareRatio;
  final double? exactAmount;
  final double? percentage;
  final bool isSettled;
  final DateTime? settledAt;
  final String? avatarInitials;

  const BillParticipant({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.paidUpfront = 0.0,
    this.shareRatio = 1.0,
    this.exactAmount,
    this.percentage,
    this.isSettled = false,
    this.settledAt,
    this.avatarInitials,
  });

  String get initials {
    if (avatarInitials != null && avatarInitials!.isNotEmpty) {
      return avatarInitials!;
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(' ');
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length > 2 ? 2 : 1).toUpperCase();
  }

  BillParticipant copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    double? paidUpfront,
    double? shareRatio,
    double? exactAmount,
    double? percentage,
    bool? isSettled,
    DateTime? settledAt,
    String? avatarInitials,
  }) {
    return BillParticipant(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      paidUpfront: paidUpfront ?? this.paidUpfront,
      shareRatio: shareRatio ?? this.shareRatio,
      exactAmount: exactAmount ?? this.exactAmount,
      percentage: percentage ?? this.percentage,
      isSettled: isSettled ?? this.isSettled,
      settledAt: settledAt ?? this.settledAt,
      avatarInitials: avatarInitials ?? this.avatarInitials,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'paidUpfront': paidUpfront,
        'shareRatio': shareRatio,
        'exactAmount': exactAmount,
        'percentage': percentage,
        'isSettled': isSettled,
        'settledAt': settledAt?.toIso8601String(),
        'avatarInitials': avatarInitials,
      };

  factory BillParticipant.fromMap(Map<String, dynamic> map) {
    return BillParticipant(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      paidUpfront: (map['paidUpfront'] as num?)?.toDouble() ?? 0.0,
      shareRatio: (map['shareRatio'] as num?)?.toDouble() ?? 1.0,
      exactAmount: (map['exactAmount'] as num?)?.toDouble(),
      percentage: (map['percentage'] as num?)?.toDouble(),
      isSettled: map['isSettled'] as bool? ?? false,
      settledAt: map['settledAt'] != null
          ? DateTime.tryParse(map['settledAt'] as String)
          : null,
      avatarInitials: map['avatarInitials'] as String?,
    );
  }
}

/// Tax, service charge, tip, and discount configuration
class TaxAndServiceConfig {
  final double taxPercent; // e.g. 11.0% Indonesian PPN / PB1 Resto
  final double servicePercent; // e.g. 5.0% or 10.0% Service Charge
  final double tipAmount; // e.g. Rp 20.000 flat tip
  final double discountAmount; // e.g. Rp 50.000 voucher
  final double discountPercent; // e.g. 10.0% promo discount
  final TaxDistributionMethod distributionMethod;
  final BillRoundingRule roundingRule;

  const TaxAndServiceConfig({
    this.taxPercent = 11.0,
    this.servicePercent = 5.0,
    this.tipAmount = 0.0,
    this.discountAmount = 0.0,
    this.discountPercent = 0.0,
    this.distributionMethod = TaxDistributionMethod.proportional,
    this.roundingRule = BillRoundingRule.none,
  });

  TaxAndServiceConfig copyWith({
    double? taxPercent,
    double? servicePercent,
    double? tipAmount,
    double? discountAmount,
    double? discountPercent,
    TaxDistributionMethod? distributionMethod,
    BillRoundingRule? roundingRule,
  }) {
    return TaxAndServiceConfig(
      taxPercent: taxPercent ?? this.taxPercent,
      servicePercent: servicePercent ?? this.servicePercent,
      tipAmount: tipAmount ?? this.tipAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      discountPercent: discountPercent ?? this.discountPercent,
      distributionMethod: distributionMethod ?? this.distributionMethod,
      roundingRule: roundingRule ?? this.roundingRule,
    );
  }

  Map<String, dynamic> toMap() => {
        'taxPercent': taxPercent,
        'servicePercent': servicePercent,
        'tipAmount': tipAmount,
        'discountAmount': discountAmount,
        'discountPercent': discountPercent,
        'distributionMethod': distributionMethod.name,
        'roundingRule': roundingRule.name,
      };

  factory TaxAndServiceConfig.fromMap(Map<String, dynamic> map) {
    return TaxAndServiceConfig(
      taxPercent: (map['taxPercent'] as num?)?.toDouble() ?? 11.0,
      servicePercent: (map['servicePercent'] as num?)?.toDouble() ?? 5.0,
      tipAmount: (map['tipAmount'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (map['discountAmount'] as num?)?.toDouble() ?? 0.0,
      discountPercent: (map['discountPercent'] as num?)?.toDouble() ?? 0.0,
      distributionMethod: TaxDistributionMethod.values.firstWhere(
        (e) => e.name == map['distributionMethod'],
        orElse: () => TaxDistributionMethod.proportional,
      ),
      roundingRule: BillRoundingRule.values.firstWhere(
        (e) => e.name == map['roundingRule'],
        orElse: () => BillRoundingRule.none,
      ),
    );
  }
}

/// Calculated share for a participant
class ParticipantShare {
  final String participantId;
  final String participantName;
  final double itemsSubtotal;
  final double taxShare;
  final double serviceShare;
  final double tipShare;
  final double discountShare;
  final double rawTotalShare;
  final double finalShare; // After rounding rule applied
  final double roundingDelta;
  final double paidUpfront;
  final double netBalance; // positive = creditor (receives), negative = debtor (owes)

  const ParticipantShare({
    required this.participantId,
    required this.participantName,
    required this.itemsSubtotal,
    required this.taxShare,
    required this.serviceShare,
    required this.tipShare,
    required this.discountShare,
    required this.rawTotalShare,
    required this.finalShare,
    required this.roundingDelta,
    required this.paidUpfront,
    required this.netBalance,
  });

  bool get isDebtor => netBalance < -0.01;
  bool get isCreditor => netBalance > 0.01;
  bool get isBalanced => !isDebtor && !isCreditor;

  double get amountOwed => isDebtor ? netBalance.abs() : 0.0;
  double get amountToReceive => isCreditor ? netBalance : 0.0;

  Map<String, dynamic> toMap() => {
        'participantId': participantId,
        'participantName': participantName,
        'itemsSubtotal': itemsSubtotal,
        'taxShare': taxShare,
        'serviceShare': serviceShare,
        'tipShare': tipShare,
        'discountShare': discountShare,
        'rawTotalShare': rawTotalShare,
        'finalShare': finalShare,
        'roundingDelta': roundingDelta,
        'paidUpfront': paidUpfront,
        'netBalance': netBalance,
      };

  factory ParticipantShare.fromMap(Map<String, dynamic> map) {
    return ParticipantShare(
      participantId: map['participantId'] as String,
      participantName: map['participantName'] as String,
      itemsSubtotal: (map['itemsSubtotal'] as num).toDouble(),
      taxShare: (map['taxShare'] as num).toDouble(),
      serviceShare: (map['serviceShare'] as num).toDouble(),
      tipShare: (map['tipShare'] as num).toDouble(),
      discountShare: (map['discountShare'] as num).toDouble(),
      rawTotalShare: (map['rawTotalShare'] as num).toDouble(),
      finalShare: (map['finalShare'] as num).toDouble(),
      roundingDelta: (map['roundingDelta'] as num?)?.toDouble() ?? 0.0,
      paidUpfront: (map['paidUpfront'] as num).toDouble(),
      netBalance: (map['netBalance'] as num).toDouble(),
    );
  }
}

/// Minimized settlement debt transaction between 2 participants
class SettlementDebt {
  final String id;
  final String fromParticipantId;
  final String fromName;
  final String toParticipantId;
  final String toName;
  final double amount;
  final bool isSettled;
  final DateTime? settledAt;
  final String? qrisPayload;
  final String? referenceCode;

  const SettlementDebt({
    required this.id,
    required this.fromParticipantId,
    required this.fromName,
    required this.toParticipantId,
    required this.toName,
    required this.amount,
    this.isSettled = false,
    this.settledAt,
    this.qrisPayload,
    this.referenceCode,
  });

  SettlementDebt copyWith({
    String? id,
    String? fromParticipantId,
    String? fromName,
    String? toParticipantId,
    String? toName,
    double? amount,
    bool? isSettled,
    DateTime? settledAt,
    String? qrisPayload,
    String? referenceCode,
  }) {
    return SettlementDebt(
      id: id ?? this.id,
      fromParticipantId: fromParticipantId ?? this.fromParticipantId,
      fromName: fromName ?? this.fromName,
      toParticipantId: toParticipantId ?? this.toParticipantId,
      toName: toName ?? this.toName,
      amount: amount ?? this.amount,
      isSettled: isSettled ?? this.isSettled,
      settledAt: settledAt ?? this.settledAt,
      qrisPayload: qrisPayload ?? this.qrisPayload,
      referenceCode: referenceCode ?? this.referenceCode,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'fromParticipantId': fromParticipantId,
        'fromName': fromName,
        'toParticipantId': toParticipantId,
        'toName': toName,
        'amount': amount,
        'isSettled': isSettled,
        'settledAt': settledAt?.toIso8601String(),
        'qrisPayload': qrisPayload,
        'referenceCode': referenceCode,
      };

  factory SettlementDebt.fromMap(Map<String, dynamic> map) {
    return SettlementDebt(
      id: map['id'] as String,
      fromParticipantId: map['fromParticipantId'] as String,
      fromName: map['fromName'] as String,
      toParticipantId: map['toParticipantId'] as String,
      toName: map['toName'] as String,
      amount: (map['amount'] as num).toDouble(),
      isSettled: map['isSettled'] as bool? ?? false,
      settledAt: map['settledAt'] != null
          ? DateTime.tryParse(map['settledAt'] as String)
          : null,
      qrisPayload: map['qrisPayload'] as String?,
      referenceCode: map['referenceCode'] as String?,
    );
  }
}

/// Complete multi-payer bill split session
class BillSplitSession {
  final String id;
  final String userId;
  final String title;
  final DateTime date;
  final String currency;
  final String? merchantName;
  final String hostName;
  final String payeeNmid;
  final String acquirerCode;
  final String merchantCity;
  final String postalCode;
  final String? pocketId;
  final SplitMethod splitMethod;
  final TaxAndServiceConfig taxConfig;
  final List<BillItem> items;
  final List<BillParticipant> participants;
  final List<ParticipantShare> shares;
  final List<SettlementDebt> settlementDebts;
  final double subtotal;
  final double taxTotal;
  final double serviceTotal;
  final double tipTotal;
  final double discountTotal;
  final double grandTotal;
  final double totalPaidUpfront;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BillSplitSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.date,
    this.currency = 'IDR',
    this.merchantName,
    required this.hostName,
    this.payeeNmid = 'ID1020039201940',
    this.acquirerCode = 'BCA',
    this.merchantCity = 'JAKARTA',
    this.postalCode = '10310',
    this.pocketId,
    this.splitMethod = SplitMethod.itemized,
    this.taxConfig = const TaxAndServiceConfig(),
    this.items = const [],
    this.participants = const [],
    this.shares = const [],
    this.settlementDebts = const [],
    this.subtotal = 0.0,
    this.taxTotal = 0.0,
    this.serviceTotal = 0.0,
    this.tipTotal = 0.0,
    this.discountTotal = 0.0,
    this.grandTotal = 0.0,
    this.totalPaidUpfront = 0.0,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  int get settledDebtsCount =>
      settlementDebts.where((d) => d.isSettled).length;

  bool get isFullySettled =>
      settlementDebts.isNotEmpty && settlementDebts.every((d) => d.isSettled);

  String get formattedGrandTotal {
    final fmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
      decimalDigits: 0,
    );
    return fmt.format(grandTotal).replaceAll(',00', '');
  }

  BillSplitSession copyWith({
    String? id,
    String? userId,
    String? title,
    DateTime? date,
    String? currency,
    String? merchantName,
    String? hostName,
    String? payeeNmid,
    String? acquirerCode,
    String? merchantCity,
    String? postalCode,
    String? pocketId,
    SplitMethod? splitMethod,
    TaxAndServiceConfig? taxConfig,
    List<BillItem>? items,
    List<BillParticipant>? participants,
    List<ParticipantShare>? shares,
    List<SettlementDebt>? settlementDebts,
    double? subtotal,
    double? taxTotal,
    double? serviceTotal,
    double? tipTotal,
    double? discountTotal,
    double? grandTotal,
    double? totalPaidUpfront,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BillSplitSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      date: date ?? this.date,
      currency: currency ?? this.currency,
      merchantName: merchantName ?? this.merchantName,
      hostName: hostName ?? this.hostName,
      payeeNmid: payeeNmid ?? this.payeeNmid,
      acquirerCode: acquirerCode ?? this.acquirerCode,
      merchantCity: merchantCity ?? this.merchantCity,
      postalCode: postalCode ?? this.postalCode,
      pocketId: pocketId ?? this.pocketId,
      splitMethod: splitMethod ?? this.splitMethod,
      taxConfig: taxConfig ?? this.taxConfig,
      items: items ?? this.items,
      participants: participants ?? this.participants,
      shares: shares ?? this.shares,
      settlementDebts: settlementDebts ?? this.settlementDebts,
      subtotal: subtotal ?? this.subtotal,
      taxTotal: taxTotal ?? this.taxTotal,
      serviceTotal: serviceTotal ?? this.serviceTotal,
      tipTotal: tipTotal ?? this.tipTotal,
      discountTotal: discountTotal ?? this.discountTotal,
      grandTotal: grandTotal ?? this.grandTotal,
      totalPaidUpfront: totalPaidUpfront ?? this.totalPaidUpfront,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'date': date.toIso8601String(),
        'currency': currency,
        'merchant_name': merchantName,
        'host_name': hostName,
        'payee_nmid': payeeNmid,
        'acquirer_code': acquirerCode,
        'merchant_city': merchantCity,
        'postal_code': postalCode,
        'pocket_id': pocketId,
        'split_method': splitMethod.name,
        'tax_config': jsonEncode(taxConfig.toMap()),
        'items_json': jsonEncode(items.map((i) => i.toMap()).toList()),
        'participants_json':
            jsonEncode(participants.map((p) => p.toMap()).toList()),
        'shares_json': jsonEncode(shares.map((s) => s.toMap()).toList()),
        'debts_json': jsonEncode(settlementDebts.map((d) => d.toMap()).toList()),
        'subtotal': subtotal,
        'tax_total': taxTotal,
        'service_total': serviceTotal,
        'tip_total': tipTotal,
        'discount_total': discountTotal,
        'grand_total': grandTotal,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory BillSplitSession.fromMap(Map<String, dynamic> map) {
    TaxAndServiceConfig taxConf = const TaxAndServiceConfig();
    if (map['tax_config'] != null) {
      try {
        final decoded = map['tax_config'] is String
            ? jsonDecode(map['tax_config'] as String)
            : map['tax_config'];
        taxConf = TaxAndServiceConfig.fromMap(decoded as Map<String, dynamic>);
      } catch (_) {}
    }

    List<BillItem> itemsList = [];
    if (map['items_json'] != null) {
      try {
        final decoded = map['items_json'] is String
            ? jsonDecode(map['items_json'] as String)
            : map['items_json'];
        if (decoded is List) {
          itemsList = decoded
              .map((e) => BillItem.fromMap(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    List<BillParticipant> participantsList = [];
    if (map['participants_json'] != null) {
      try {
        final decoded = map['participants_json'] is String
            ? jsonDecode(map['participants_json'] as String)
            : map['participants_json'];
        if (decoded is List) {
          participantsList = decoded
              .map((e) => BillParticipant.fromMap(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    List<ParticipantShare> sharesList = [];
    if (map['shares_json'] != null) {
      try {
        final decoded = map['shares_json'] is String
            ? jsonDecode(map['shares_json'] as String)
            : map['shares_json'];
        if (decoded is List) {
          sharesList = decoded
              .map((e) => ParticipantShare.fromMap(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    List<SettlementDebt> debtsList = [];
    if (map['debts_json'] != null) {
      try {
        final decoded = map['debts_json'] is String
            ? jsonDecode(map['debts_json'] as String)
            : map['debts_json'];
        if (decoded is List) {
          debtsList = decoded
              .map((e) => SettlementDebt.fromMap(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    final double totalUpfront = participantsList.fold(
      0.0,
      (sum, p) => sum + p.paidUpfront,
    );

    return BillSplitSession(
      id: map['id'] as String,
      userId: map['user_id'] as String? ?? 'user_default',
      title: map['title'] as String,
      date: DateTime.tryParse(map['date'] as String) ?? DateTime.now(),
      currency: map['currency'] as String? ?? 'IDR',
      merchantName: map['merchant_name'] as String?,
      hostName: map['host_name'] as String? ?? 'Alex',
      payeeNmid: map['payee_nmid'] as String? ?? 'ID1020039201940',
      acquirerCode: map['acquirer_code'] as String? ?? 'BCA',
      merchantCity: map['merchant_city'] as String? ?? 'JAKARTA',
      postalCode: map['postal_code'] as String? ?? '10310',
      pocketId: map['pocket_id'] as String?,
      splitMethod: SplitMethod.values.firstWhere(
        (e) => e.name == map['split_method'],
        orElse: () => SplitMethod.itemized,
      ),
      taxConfig: taxConf,
      items: itemsList,
      participants: participantsList,
      shares: sharesList,
      settlementDebts: debtsList,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      taxTotal: (map['tax_total'] as num?)?.toDouble() ?? 0.0,
      serviceTotal: (map['service_total'] as num?)?.toDouble() ?? 0.0,
      tipTotal: (map['tip_total'] as num?)?.toDouble() ?? 0.0,
      discountTotal: (map['discount_total'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (map['grand_total'] as num?)?.toDouble() ?? 0.0,
      totalPaidUpfront: totalUpfront,
      isArchived: (map['is_archived'] as int?) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
