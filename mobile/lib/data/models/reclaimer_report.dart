import 'dart:convert';

/// The kind of orphan financial entity detected by the reclaimer worker.
enum ReclaimedEntityType {
  subpocket,
  goalEnvelope,
}

/// Represents an individual orphan subpocket or goal allocation envelope.
class OrphanItem {
  final String id;
  final String name;
  final ReclaimedEntityType type;
  final String originalPocketId;
  final double amount;
  final double targetAmount;
  final String? notes;

  const OrphanItem({
    required this.id,
    required this.name,
    required this.type,
    required this.originalPocketId,
    required this.amount,
    this.targetAmount = 0.0,
    this.notes,
  });

  bool get isSubpocket => type == ReclaimedEntityType.subpocket;
  bool get isGoal => type == ReclaimedEntityType.goalEnvelope;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type.name,
        'original_pocket_id': originalPocketId,
        'amount': amount,
        'target_amount': targetAmount,
        if (notes != null) 'notes': notes,
      };

  factory OrphanItem.fromMap(Map<String, dynamic> map) {
    return OrphanItem(
      id: map['id']?.toString() ?? '',
      name: map['name'] as String? ?? 'Unnamed Envelope',
      type: map['type'] == 'goalEnvelope'
          ? ReclaimedEntityType.goalEnvelope
          : ReclaimedEntityType.subpocket,
      originalPocketId: map['original_pocket_id']?.toString() ??
          map['originalPocketId']?.toString() ??
          '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      targetAmount: (map['target_amount'] as num?)?.toDouble() ??
          (map['targetAmount'] as num?)?.toDouble() ??
          0.0,
      notes: map['notes'] as String?,
    );
  }

  String toJson() => jsonEncode(toMap());
  factory OrphanItem.fromJson(String source) =>
      OrphanItem.fromMap(jsonDecode(source) as Map<String, dynamic>);
}

/// Diagnostic health report containing all active orphan envelopes and stranded funds.
class ReclaimerScanReport {
  final DateTime timestamp;
  final List<OrphanItem> orphanSubpockets;
  final List<OrphanItem> orphanGoals;
  final double totalStrandedSubpocketFunds;
  final double totalStrandedGoalFunds;
  final double totalStrandedFunds;

  const ReclaimerScanReport({
    required this.timestamp,
    required this.orphanSubpockets,
    required this.orphanGoals,
    required this.totalStrandedSubpocketFunds,
    required this.totalStrandedGoalFunds,
    required this.totalStrandedFunds,
  });

  bool get hasOrphans =>
      orphanSubpockets.isNotEmpty || orphanGoals.isNotEmpty;
  int get totalOrphansCount =>
      orphanSubpockets.length + orphanGoals.length;

  factory ReclaimerScanReport.empty() => ReclaimerScanReport(
        timestamp: DateTime.now(),
        orphanSubpockets: const [],
        orphanGoals: const [],
        totalStrandedSubpocketFunds: 0.0,
        totalStrandedGoalFunds: 0.0,
        totalStrandedFunds: 0.0,
      );
}

/// Persisted audit log documenting the execution of an automated or manual fund reclaim sweep.
class ReclaimerExecutionReport {
  final String id;
  final DateTime timestamp;
  final int reclaimedSubpocketsCount;
  final int reclaimedGoalsCount;
  final double totalFundsReclaimed;
  final String destinationPocketId;
  final String destinationPocketName;
  final List<OrphanItem> items;

  const ReclaimerExecutionReport({
    required this.id,
    required this.timestamp,
    required this.reclaimedSubpocketsCount,
    required this.reclaimedGoalsCount,
    required this.totalFundsReclaimed,
    required this.destinationPocketId,
    required this.destinationPocketName,
    required this.items,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'reclaimed_subpockets_count': reclaimedSubpocketsCount,
        'reclaimed_goals_count': reclaimedGoalsCount,
        'total_funds_reclaimed': totalFundsReclaimed,
        'destination_pocket_id': destinationPocketId,
        'destination_pocket_name': destinationPocketName,
        'details_json': jsonEncode(items.map((i) => i.toMap()).toList()),
      };

  factory ReclaimerExecutionReport.fromMap(Map<String, dynamic> map) {
    List<OrphanItem> parsedItems = [];
    final detailsRaw = map['details_json'];
    if (detailsRaw != null && detailsRaw.toString().isNotEmpty) {
      try {
        final decoded = jsonDecode(detailsRaw.toString()) as List<dynamic>;
        parsedItems = decoded
            .map((e) => OrphanItem.fromMap(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    return ReclaimerExecutionReport(
      id: map['id']?.toString() ?? '',
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      reclaimedSubpocketsCount:
          (map['reclaimed_subpockets_count'] as num?)?.toInt() ?? 0,
      reclaimedGoalsCount:
          (map['reclaimed_goals_count'] as num?)?.toInt() ?? 0,
      totalFundsReclaimed:
          (map['total_funds_reclaimed'] as num?)?.toDouble() ?? 0.0,
      destinationPocketId: map['destination_pocket_id']?.toString() ?? '',
      destinationPocketName:
          map['destination_pocket_name']?.toString() ?? 'Main Wallet',
      items: parsedItems,
    );
  }

  String toJson() => jsonEncode(toMap());
  factory ReclaimerExecutionReport.fromJson(String source) =>
      ReclaimerExecutionReport.fromMap(
          jsonDecode(source) as Map<String, dynamic>);
}
