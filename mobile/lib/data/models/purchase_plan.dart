import 'package:peggy/data/models/simulation_scenario.dart';

enum PurchasePlanStatus { planned, completed, abandoned }

class CoolingOffPeriod {
  final DateTime startedAt;
  final DateTime reviewAt;
  final int durationMinutes;

  const CoolingOffPeriod({
    required this.startedAt,
    required this.reviewAt,
    required this.durationMinutes,
  });

  Map<String, dynamic> toJson() => {
    'startedAt': startedAt.toUtc().toIso8601String(),
    'reviewAt': reviewAt.toUtc().toIso8601String(),
    'durationMinutes': durationMinutes,
  };

  factory CoolingOffPeriod.fromJson(Map<String, dynamic> json) =>
      CoolingOffPeriod(
        startedAt: DateTime.parse(json['startedAt'] as String).toLocal(),
        reviewAt: DateTime.parse(json['reviewAt'] as String).toLocal(),
        durationMinutes: (json['durationMinutes'] as num).toInt(),
      );
}

class PurchasePlan {
  final String id;
  final String name;
  final double amount;
  final String? productUrl;
  final DateTime? targetDate;
  final String? fundingPocketId;
  final double reserveAmount;
  final String? notes;
  final PurchasePlanStatus status;
  final bool coolingOffEnabled;
  final List<CoolingOffPeriod> coolingOffHistory;
  final String? scenarioId;
  final SimulationScenario? scenarioSnapshot;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PurchasePlan({
    required this.id,
    required this.name,
    required this.amount,
    this.productUrl,
    this.targetDate,
    this.fundingPocketId,
    this.reserveAmount = 0,
    this.notes,
    this.status = PurchasePlanStatus.planned,
    this.coolingOffEnabled = true,
    this.coolingOffHistory = const [],
    this.scenarioId,
    this.scenarioSnapshot,
    required this.createdAt,
    required this.updatedAt,
  });

  CoolingOffPeriod? get activeCoolingOff =>
      coolingOffHistory.isEmpty ? null : coolingOffHistory.last;

  bool isReadyForReview(DateTime now) {
    final period = activeCoolingOff;
    return status == PurchasePlanStatus.planned &&
        coolingOffEnabled &&
        period != null &&
        !now.isBefore(period.reviewAt);
  }

  PurchasePlan copyWith({
    String? name,
    double? amount,
    String? productUrl,
    bool clearProductUrl = false,
    DateTime? targetDate,
    bool clearTargetDate = false,
    String? fundingPocketId,
    bool clearFundingPocketId = false,
    double? reserveAmount,
    String? notes,
    bool clearNotes = false,
    PurchasePlanStatus? status,
    bool? coolingOffEnabled,
    List<CoolingOffPeriod>? coolingOffHistory,
    String? scenarioId,
    bool clearScenarioId = false,
    SimulationScenario? scenarioSnapshot,
    bool clearScenarioSnapshot = false,
    DateTime? updatedAt,
  }) => PurchasePlan(
    id: id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    productUrl: clearProductUrl ? null : (productUrl ?? this.productUrl),
    targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
    fundingPocketId: clearFundingPocketId
        ? null
        : (fundingPocketId ?? this.fundingPocketId),
    reserveAmount: reserveAmount ?? this.reserveAmount,
    notes: clearNotes ? null : (notes ?? this.notes),
    status: status ?? this.status,
    coolingOffEnabled: coolingOffEnabled ?? this.coolingOffEnabled,
    coolingOffHistory: coolingOffHistory ?? this.coolingOffHistory,
    scenarioId: clearScenarioId ? null : (scenarioId ?? this.scenarioId),
    scenarioSnapshot: clearScenarioSnapshot
        ? null
        : (scenarioSnapshot ?? this.scenarioSnapshot),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'productUrl': productUrl,
    'targetDate': targetDate?.toIso8601String(),
    'fundingPocketId': fundingPocketId,
    'reserveAmount': reserveAmount,
    'notes': notes,
    'status': status.name,
    'coolingOffEnabled': coolingOffEnabled,
    'coolingOffHistory': coolingOffHistory
        .map((entry) => entry.toJson())
        .toList(),
    'scenarioId': scenarioId,
    'scenarioSnapshot': scenarioSnapshot?.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory PurchasePlan.fromJson(Map<String, dynamic> json) => PurchasePlan(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    productUrl: json['productUrl'] as String?,
    targetDate: json['targetDate'] == null
        ? null
        : DateTime.tryParse(json['targetDate'] as String),
    fundingPocketId: json['fundingPocketId'] as String?,
    reserveAmount: (json['reserveAmount'] as num?)?.toDouble() ?? 0,
    notes: json['notes'] as String?,
    status: PurchasePlanStatus.values.firstWhere(
      (value) => value.name == json['status'],
      orElse: () => PurchasePlanStatus.planned,
    ),
    coolingOffEnabled: json['coolingOffEnabled'] as bool? ?? true,
    coolingOffHistory: (json['coolingOffHistory'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(CoolingOffPeriod.fromJson)
        .toList(),
    scenarioId: json['scenarioId'] as String?,
    scenarioSnapshot: json['scenarioSnapshot'] is Map<String, dynamic>
        ? SimulationScenario.fromJson(
            json['scenarioSnapshot'] as Map<String, dynamic>,
          )
        : null,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}
