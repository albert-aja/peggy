import 'package:intl/intl.dart';

/// Distinguishes the originating recurring subsystem of a snoozed commitment.
enum SnoozeCommitmentType {
  /// Automated background rule managed by SchedulerService.
  recurringRule,

  /// Planned calendar obligation managed by FinancialObligationService.
  obligation,
}

/// Dynamic action state of a snoozed commitment within the digest interaction session.
enum SnoozeDigestActionState {
  /// Awaiting user resolution.
  none,

  /// User 1-tapped "Execute Now".
  executed,

  /// User 1-tapped "Re-Snooze +3 Days".
  reSnoozed,

  /// User 1-tapped "Skip Cycle".
  skipped,
}

/// Represents a single recurring commitment currently nearing the expiration
/// of its snooze window, ready for user 1-tap resolution.
class SnoozeDigestItem {
  final String id;
  final String sourceId;
  final SnoozeCommitmentType type;
  final String title;
  final double amount;
  final String currency;
  final String category;
  final DateTime snoozedUntil;
  final DateTime? originalDueDate;
  final String cadenceLabel;
  final SnoozeDigestActionState actionState;
  final DateTime? actionTakenAt;
  final String? notes;

  const SnoozeDigestItem({
    required this.id,
    required this.sourceId,
    required this.type,
    required this.title,
    required this.amount,
    this.currency = 'IDR',
    this.category = 'general',
    required this.snoozedUntil,
    this.originalDueDate,
    this.cadenceLabel = 'Monthly',
    this.actionState = SnoozeDigestActionState.none,
    this.actionTakenAt,
    this.notes,
  });

  bool get isExpired => snoozedUntil.isBefore(DateTime.now());

  int get hoursUntilExpiration {
    final diff = snoozedUntil.difference(DateTime.now());
    return diff.inHours;
  }

  bool get isExpiringToday {
    final now = DateTime.now();
    return snoozedUntil.year == now.year &&
        snoozedUntil.month == now.month &&
        snoozedUntil.day == now.day;
  }

  bool get isResolved => actionState != SnoozeDigestActionState.none;

  String get expirationBadgeText {
    if (isExpired) return 'Snooze Expired';
    if (isExpiringToday) return 'Wakes Up Today';
    final hours = hoursUntilExpiration;
    if (hours <= 24) return 'Expires in ${hours}h';
    final days = (hours / 24).ceil();
    return 'Expires in ${days}d';
  }

  String get formattedAmount {
    final formatter = NumberFormat('#,##0', 'id_ID');
    final formatted = formatter.format(amount.abs().round());
    return '$currency $formatted';
  }

  String get formattedSnoozeDate {
    return DateFormat('EEE, MMM d, yyyy').format(snoozedUntil);
  }

  String get formattedOriginalDate {
    if (originalDueDate == null) return 'N/A';
    return DateFormat('MMM d, yyyy').format(originalDueDate!);
  }

  SnoozeDigestItem copyWith({
    String? id,
    String? sourceId,
    SnoozeCommitmentType? type,
    String? title,
    double? amount,
    String? currency,
    String? category,
    DateTime? snoozedUntil,
    DateTime? originalDueDate,
    String? cadenceLabel,
    SnoozeDigestActionState? actionState,
    DateTime? actionTakenAt,
    String? notes,
  }) {
    return SnoozeDigestItem(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      type: type ?? this.type,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      originalDueDate: originalDueDate ?? this.originalDueDate,
      cadenceLabel: cadenceLabel ?? this.cadenceLabel,
      actionState: actionState ?? this.actionState,
      actionTakenAt: actionTakenAt ?? this.actionTakenAt,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'type': type.name,
        'title': title,
        'amount': amount,
        'currency': currency,
        'category': category,
        'snoozedUntil': snoozedUntil.toIso8601String(),
        'originalDueDate': originalDueDate?.toIso8601String(),
        'cadenceLabel': cadenceLabel,
        'actionState': actionState.name,
        'actionTakenAt': actionTakenAt?.toIso8601String(),
        'notes': notes,
      };

  factory SnoozeDigestItem.fromJson(Map<String, dynamic> json) {
    return SnoozeDigestItem(
      id: json['id'] as String,
      sourceId: json['sourceId'] as String,
      type: SnoozeCommitmentType.values.byName(
        json['type'] as String? ?? 'recurringRule',
      ),
      title: json['title'] as String? ?? 'Commitment',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'IDR',
      category: json['category'] as String? ?? 'general',
      snoozedUntil: DateTime.tryParse(json['snoozedUntil'] as String? ?? '') ??
          DateTime.now(),
      originalDueDate: json['originalDueDate'] != null
          ? DateTime.tryParse(json['originalDueDate'] as String)
          : null,
      cadenceLabel: json['cadenceLabel'] as String? ?? 'Monthly',
      actionState: SnoozeDigestActionState.values.byName(
        json['actionState'] as String? ?? 'none',
      ),
      actionTakenAt: json['actionTakenAt'] != null
          ? DateTime.tryParse(json['actionTakenAt'] as String)
          : null,
      notes: json['notes'] as String?,
    );
  }
}

/// Aggregated daily summary model representing the entire morning snooze digest.
class SnoozeDigestSummary {
  final DateTime generatedAt;
  final List<SnoozeDigestItem> items;

  const SnoozeDigestSummary({
    required this.generatedAt,
    required this.items,
  });

  int get totalCount => items.length;

  double get totalAmount => items.fold(0.0, (sum, item) => sum + item.amount);

  int get pendingCount =>
      items.where((i) => i.actionState == SnoozeDigestActionState.none).length;

  int get executedCount => items
      .where((i) => i.actionState == SnoozeDigestActionState.executed)
      .length;

  int get reSnoozedCount => items
      .where((i) => i.actionState == SnoozeDigestActionState.reSnoozed)
      .length;

  int get skippedCount => items
      .where((i) => i.actionState == SnoozeDigestActionState.skipped)
      .length;

  bool get allResolved => totalCount > 0 && pendingCount == 0;

  String get formattedTotal {
    final formatter = NumberFormat('#,##0', 'id_ID');
    final formatted = formatter.format(totalAmount.abs().round());
    return 'Rp $formatted';
  }

  SnoozeDigestSummary copyWithItemAction({
    required String itemId,
    required SnoozeDigestActionState actionState,
  }) {
    final updatedList = items.map((i) {
      if (i.id == itemId) {
        return i.copyWith(
          actionState: actionState,
          actionTakenAt: DateTime.now(),
        );
      }
      return i;
    }).toList();

    return SnoozeDigestSummary(
      generatedAt: generatedAt,
      items: updatedList,
    );
  }
}
