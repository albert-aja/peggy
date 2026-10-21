import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Priority levels for a financial goal / wishlist item.
enum GoalPriority {
  low,
  medium,
  high,
  urgent;

  String get displayName {
    switch (this) {
      case GoalPriority.low:
        return 'Low';
      case GoalPriority.medium:
        return 'Medium';
      case GoalPriority.high:
        return 'High';
      case GoalPriority.urgent:
        return 'Urgent';
    }
  }

  Color get color {
    switch (this) {
      case GoalPriority.low:
        return Colors.blueGrey;
      case GoalPriority.medium:
        return Colors.blue;
      case GoalPriority.high:
        return Colors.orange;
      case GoalPriority.urgent:
        return Colors.red;
    }
  }

  static GoalPriority fromString(String? val) {
    if (val == null) return GoalPriority.medium;
    switch (val.toLowerCase().trim()) {
      case 'low':
        return GoalPriority.low;
      case 'high':
        return GoalPriority.high;
      case 'urgent':
        return GoalPriority.urgent;
      case 'medium':
      default:
        return GoalPriority.medium;
    }
  }
}

/// Lifecycle statuses for a wishlist item transitioning into an active goal.
enum GoalStatus {
  wishlist,    // Planning/dreaming; no active funds allocated yet
  inProgress,  // Actively accumulating virtual allocations
  reached,     // Fully funded (allocated >= target), ready to purchase
  purchased,   // Item purchased; financial fulfillment logged
  abandoned;   // Discarded / no longer wanted

  String get displayName {
    switch (this) {
      case GoalStatus.wishlist:
        return 'Wishlist';
      case GoalStatus.inProgress:
        return 'In Progress';
      case GoalStatus.reached:
        return 'Ready to Buy';
      case GoalStatus.purchased:
        return 'Purchased';
      case GoalStatus.abandoned:
        return 'Archived';
    }
  }

  Color get color {
    switch (this) {
      case GoalStatus.wishlist:
        return Colors.purple;
      case GoalStatus.inProgress:
        return Colors.blue;
      case GoalStatus.reached:
        return Colors.green;
      case GoalStatus.purchased:
        return Colors.teal;
      case GoalStatus.abandoned:
        return Colors.grey;
    }
  }

  static GoalStatus fromString(String? val) {
    if (val == null) return GoalStatus.wishlist;
    switch (val.toLowerCase().trim()) {
      case 'in_progress':
      case 'inprogress':
        return GoalStatus.inProgress;
      case 'reached':
      case 'completed':
        return GoalStatus.reached;
      case 'purchased':
        return GoalStatus.purchased;
      case 'abandoned':
      case 'archived':
        return GoalStatus.abandoned;
      case 'wishlist':
      default:
        return GoalStatus.wishlist;
    }
  }

  String toDbString() {
    switch (this) {
      case GoalStatus.inProgress:
        return 'in_progress';
      case GoalStatus.reached:
        return 'reached';
      case GoalStatus.purchased:
        return 'purchased';
      case GoalStatus.abandoned:
        return 'abandoned';
      case GoalStatus.wishlist:
        return 'wishlist';
    }
  }
}

/// Milestone checkpoint within a savings goal (e.g., 25%, 50%, 75%, 100%).
class GoalMilestone {
  final int level; // 1, 2, 3, 4
  final int targetPercentage; // 25, 50, 75, 100
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final double targetAmount;
  final bool isAchieved;

  const GoalMilestone({
    required this.level,
    required this.targetPercentage,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.targetAmount,
    required this.isAchieved,
  });

  Map<String, dynamic> toJson() => {
    'level': level,
    'target_percentage': targetPercentage,
    'title': title,
    'description': description,
    'target_amount': targetAmount,
    'is_achieved': isAchieved,
  };
}

/// Member participating in a collaborative shared goal pocket.
class GoalMember {
  final String id;
  final String name;
  final String? email;
  final String role; // 'owner', 'contributor', 'viewer'
  final double totalContributed;

  const GoalMember({
    required this.id,
    required this.name,
    this.email,
    this.role = 'contributor',
    this.totalContributed = 0.0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (email != null) 'email': email,
    'role': role,
    'total_contributed': totalContributed,
  };

  factory GoalMember.fromJson(Map<String, dynamic> json) => GoalMember(
    id: json['id']?.toString() ?? '',
    name: json['name'] as String? ?? 'Collaborator',
    email: json['email'] as String?,
    role: json['role'] as String? ?? 'contributor',
    totalContributed: (json['total_contributed'] as num?)?.toDouble() ?? 0.0,
  );
}

/// Record of an individual deposit / virtual contribution to a goal pocket.
class GoalContribution {
  final String id;
  final String goalId;
  final String userId;
  final String userName;
  final double amount;
  final DateTime date;
  final String? sourcePocketName;
  final String? note;

  const GoalContribution({
    required this.id,
    required this.goalId,
    required this.userId,
    required this.userName,
    required this.amount,
    required this.date,
    this.sourcePocketName,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'goal_id': goalId,
    'user_id': userId,
    'user_name': userName,
    'amount': amount,
    'date': date.toIso8601String(),
    if (sourcePocketName != null) 'source_pocket_name': sourcePocketName,
    if (note != null) 'note': note,
  };

  factory GoalContribution.fromJson(Map<String, dynamic> json) => GoalContribution(
    id: json['id']?.toString() ?? '',
    goalId: json['goal_id']?.toString() ?? json['goalId']?.toString() ?? '',
    userId: json['user_id']?.toString() ?? json['userId']?.toString() ?? '',
    userName: json['user_name'] as String? ?? json['userName'] as String? ?? 'Contributor',
    amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    date: json['date'] != null
        ? DateTime.tryParse(json['date'].toString()) ?? DateTime.now()
        : DateTime.now(),
    sourcePocketName: json['source_pocket_name'] as String? ?? json['sourcePocketName'] as String?,
    note: json['note'] as String?,
  );
}

/// A financial goal or wishlist item allowing users to virtually allocate
/// funds from their pockets toward items they want to buy. Supports milestone
/// tracking, progress visualization, and collaborative shared goals.
class Goal {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final double targetAmount;
  final double allocatedAmount;
  final String? productUrl;
  final String? imageUrl;
  final DateTime? targetDate;
  final GoalPriority priority;
  final GoalStatus status;
  final String? pocketId;
  final String currency;
  final String category;
  final String? notes;
  final DateTime? purchasedAt;
  final String syncStatus;
  final int version;
  final int isDeleted;
  final bool isShared;
  final List<GoalMember> members;
  final List<GoalContribution> contributions;
  final DateTime createdAt;
  final DateTime updatedAt;

  Goal({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.targetAmount = 0.0,
    this.allocatedAmount = 0.0,
    this.productUrl,
    this.imageUrl,
    this.targetDate,
    this.priority = GoalPriority.medium,
    this.status = GoalStatus.wishlist,
    this.pocketId,
    this.currency = 'IDR',
    this.category = 'general',
    this.notes,
    this.purchasedAt,
    this.syncStatus = 'synced',
    this.version = 1,
    this.isDeleted = 0,
    this.isShared = false,
    List<GoalMember>? members,
    List<GoalContribution>? contributions,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : members = members ?? const [],
        contributions = contributions ?? const [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  // --- Financial and Progress Metrics ---

  double get progressRatio {
    if (targetAmount <= 0) return 0.0;
    return (allocatedAmount / targetAmount).clamp(0.0, 1.0);
  }

  int get percentage => (progressRatio * 100).round();

  double get remainingAmount {
    if (targetAmount <= 0) return 0.0;
    return (targetAmount - allocatedAmount).clamp(0.0, double.infinity);
  }

  bool get isFullyFunded => targetAmount > 0 && allocatedAmount >= targetAmount;

  bool get isWishlist => status == GoalStatus.wishlist;

  bool get isInProgress => status == GoalStatus.inProgress;

  bool get isPurchased => status == GoalStatus.purchased;

  bool get isReached => status == GoalStatus.reached;

  bool get hasProductLink => productUrl != null && productUrl!.trim().isNotEmpty;

  /// Returns clean host domain (e.g. 'tokopedia.com', 'shopee.co.id', 'amazon.com')
  String? get cleanProductDomain {
    if (!hasProductLink) return null;
    try {
      final uri = Uri.parse(productUrl!.trim());
      var host = uri.host.toLowerCase();
      if (host.startsWith('www.')) host = host.substring(4);
      return host.isNotEmpty ? host : null;
    } catch (_) {
      return null;
    }
  }

  String formattedTarget(String symbol) {
    final formatter = NumberFormat('#,###');
    return '$symbol ${formatter.format(targetAmount)}';
  }

  String formattedAllocated(String symbol) {
    final formatter = NumberFormat('#,###');
    return '$symbol ${formatter.format(allocatedAmount)}';
  }

  String formattedRemaining(String symbol) {
    final formatter = NumberFormat('#,###');
    return '$symbol ${formatter.format(remainingAmount)}';
  }

  // --- Milestone Tracking & Visual Metrics ---

  List<GoalMilestone> get milestones {
    final t = targetAmount > 0 ? targetAmount : 1.0;
    return [
      GoalMilestone(
        level: 1,
        targetPercentage: 25,
        title: 'Bronze Starter',
        description: 'First 25% saved — momentum established!',
        icon: Icons.shield_outlined,
        color: const Color(0xFFCD7F32), // Bronze
        targetAmount: t * 0.25,
        isAchieved: allocatedAmount >= (t * 0.25),
      ),
      GoalMilestone(
        level: 2,
        targetPercentage: 50,
        title: 'Silver Halfway',
        description: 'Halfway mark (50%) achieved!',
        icon: Icons.military_tech_outlined,
        color: const Color(0xFF94A3B8), // Silver
        targetAmount: t * 0.50,
        isAchieved: allocatedAmount >= (t * 0.50),
      ),
      GoalMilestone(
        level: 3,
        targetPercentage: 75,
        title: 'Golden Horizon',
        description: '75% funded — almost ready to purchase!',
        icon: Icons.workspace_premium_outlined,
        color: const Color(0xFFEAB308), // Gold
        targetAmount: t * 0.75,
        isAchieved: allocatedAmount >= (t * 0.75),
      ),
      GoalMilestone(
        level: 4,
        targetPercentage: 100,
        title: 'Diamond Goal',
        description: '100% Fully funded — target unlocked!',
        icon: Icons.stars_rounded,
        color: const Color(0xFF0284C7), // Diamond Cyan
        targetAmount: t,
        isAchieved: isFullyFunded,
      ),
    ];
  }

  GoalMilestone? get currentMilestone {
    final achieved = milestones.where((m) => m.isAchieved).toList();
    return achieved.isNotEmpty ? achieved.last : null;
  }

  GoalMilestone? get nextMilestone {
    final upcoming = milestones.where((m) => !m.isAchieved).toList();
    return upcoming.isNotEmpty ? upcoming.first : null;
  }

  int? get daysUntilTarget {
    if (targetDate == null) return null;
    final diff = targetDate!.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 0;
  }

  double get monthlySavingNeeded {
    final days = daysUntilTarget;
    if (days == null || days <= 0 || remainingAmount <= 0) return 0.0;
    final months = days / 30.0;
    return remainingAmount / months;
  }

  String get paceStatus {
    if (isFullyFunded) return 'Completed';
    if (targetDate == null) return 'Flexible Goal';
    final days = daysUntilTarget ?? 0;
    if (days == 0 && remainingAmount > 0) return 'Past Target Date';
    if (allocatedAmount <= 0) return 'Needs Kickstart';
    final totalSpan = targetDate!.difference(createdAt).inDays.clamp(1, 3650);
    final expectedProgress = 1.0 - (days / totalSpan);
    if (progressRatio >= expectedProgress) return 'Ahead of Schedule';
    return 'Pacing Needed';
  }

  double get totalMemberContributions {
    if (contributions.isNotEmpty) {
      return contributions.fold(0.0, (s, c) => s + c.amount);
    }
    return allocatedAmount;
  }

  // --- Serialization ---

  factory Goal.fromJson(Map<String, dynamic> json) {
    List<GoalMember> parsedMembers = [];
    if (json['members'] != null) {
      if (json['members'] is String) {
        try {
          final list = jsonDecode(json['members'] as String) as List;
          parsedMembers = list.map((e) => GoalMember.fromJson(e as Map<String, dynamic>)).toList();
        } catch (_) {}
      } else if (json['members'] is List) {
        parsedMembers = (json['members'] as List)
            .map((e) => GoalMember.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }

    List<GoalContribution> parsedContributions = [];
    if (json['contributions'] != null) {
      if (json['contributions'] is String) {
        try {
          final list = jsonDecode(json['contributions'] as String) as List;
          parsedContributions =
              list.map((e) => GoalContribution.fromJson(e as Map<String, dynamic>)).toList();
        } catch (_) {}
      } else if (json['contributions'] is List) {
        parsedContributions = (json['contributions'] as List)
            .map((e) => GoalContribution.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }

    final isSharedVal = json['is_shared'] == 1 ||
        json['is_shared'] == true ||
        json['isShared'] == true ||
        parsedMembers.length > 1;

    return Goal(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? json['userId']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      targetAmount: (json['target_amount'] as num?)?.toDouble() ??
          (json['targetAmount'] as num?)?.toDouble() ??
          0.0,
      allocatedAmount: (json['allocated_amount'] as num?)?.toDouble() ??
          (json['allocatedAmount'] as num?)?.toDouble() ??
          0.0,
      productUrl: json['product_url'] as String? ?? json['productUrl'] as String?,
      imageUrl: json['image_url'] as String? ?? json['imageUrl'] as String?,
      targetDate: json['target_date'] != null
          ? DateTime.tryParse(json['target_date'].toString())
          : (json['targetDate'] != null ? DateTime.tryParse(json['targetDate'].toString()) : null),
      priority: GoalPriority.fromString(json['priority'] as String?),
      status: GoalStatus.fromString(json['status'] as String?),
      pocketId: json['pocket_id']?.toString() ?? json['pocketId']?.toString(),
      currency: json['currency'] as String? ?? 'IDR',
      category: json['category'] as String? ?? 'general',
      notes: json['notes'] as String?,
      purchasedAt: json['purchased_at'] != null
          ? DateTime.tryParse(json['purchased_at'].toString())
          : (json['purchasedAt'] != null ? DateTime.tryParse(json['purchasedAt'].toString()) : null),
      syncStatus: json['sync_status'] as String? ?? json['syncStatus'] as String? ?? 'synced',
      version: (json['version'] as num?)?.toInt() ?? 1,
      isDeleted: (json['is_deleted'] as num?)?.toInt() ?? (json['isDeleted'] as num?)?.toInt() ?? 0,
      isShared: isSharedVal,
      members: parsedMembers,
      contributions: parsedContributions,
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
        'user_id': userId,
        'title': title,
        'description': description,
        'target_amount': targetAmount,
        'allocated_amount': allocatedAmount,
        'product_url': productUrl,
        'image_url': imageUrl,
        'target_date': targetDate != null ? DateFormat('yyyy-MM-dd').format(targetDate!) : null,
        'priority': priority.name,
        'status': status.toDbString(),
        'pocket_id': pocketId,
        'currency': currency,
        'category': category,
        'notes': notes,
        'purchased_at': purchasedAt?.toIso8601String(),
        'is_shared': isShared,
        'members': members.map((m) => m.toJson()).toList(),
        'contributions': contributions.map((c) => c.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Goal.fromMap(Map<String, dynamic> map) {
    return Goal.fromJson(map);
  }

  Map<String, dynamic> toMap({String? overrideUserId}) => {
        'id': id,
        'user_id': overrideUserId ?? userId,
        'title': title,
        'description': description,
        'target_amount': targetAmount,
        'allocated_amount': allocatedAmount,
        'product_url': productUrl,
        'image_url': imageUrl,
        'target_date': targetDate != null ? DateFormat('yyyy-MM-dd').format(targetDate!) : null,
        'priority': priority.name,
        'status': status.toDbString(),
        'pocket_id': pocketId,
        'currency': currency,
        'category': category,
        'notes': notes,
        'purchased_at': purchasedAt?.toIso8601String(),
        'sync_status': syncStatus,
        'version': version,
        'is_deleted': isDeleted,
        'is_shared': isShared ? 1 : 0,
        'members': jsonEncode(members.map((m) => m.toJson()).toList()),
        'contributions': jsonEncode(contributions.map((c) => c.toJson()).toList()),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  Goal copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    double? targetAmount,
    double? allocatedAmount,
    String? productUrl,
    String? imageUrl,
    DateTime? targetDate,
    GoalPriority? priority,
    GoalStatus? status,
    String? pocketId,
    String? currency,
    String? category,
    String? notes,
    DateTime? purchasedAt,
    String? syncStatus,
    int? version,
    int? isDeleted,
    bool? isShared,
    List<GoalMember>? members,
    List<GoalContribution>? contributions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Goal(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      targetAmount: targetAmount ?? this.targetAmount,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
      productUrl: productUrl ?? this.productUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      targetDate: targetDate ?? this.targetDate,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      pocketId: pocketId ?? this.pocketId,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      purchasedAt: purchasedAt ?? this.purchasedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      isShared: isShared ?? this.isShared,
      members: members ?? this.members,
      contributions: contributions ?? this.contributions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
