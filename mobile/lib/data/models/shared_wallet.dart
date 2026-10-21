import 'package:peggy/data/models/pocket.dart';

/// Represents a collaborator/member within a Shared Wallet.
class SharedWalletMember {
  final String id;
  final int userId;
  final String displayName;
  final String email;
  final String role; // 'Owner', 'Admin', 'Member', 'Viewer'
  final String status; // 'Active', 'Pending', 'Declined'
  final double totalContributed;
  final double totalSpent;
  final DateTime joinedAt;
  final String? avatarUrl;

  const SharedWalletMember({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    this.role = 'Member',
    this.status = 'Active',
    this.totalContributed = 0.0,
    this.totalSpent = 0.0,
    required this.joinedAt,
    this.avatarUrl,
  });

  double get netBalance => totalContributed - totalSpent;

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'displayName': displayName,
    'email': email,
    'role': role,
    'status': status,
    'totalContributed': totalContributed,
    'totalSpent': totalSpent,
    'joinedAt': joinedAt.toIso8601String(),
    if (avatarUrl != null) 'avatarUrl': avatarUrl,
  };

  factory SharedWalletMember.fromJson(Map<String, dynamic> json) => SharedWalletMember(
    id: json['id']?.toString() ?? '',
    userId: json['userId'] is int
        ? json['userId'] as int
        : int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
    displayName: json['displayName'] as String? ?? 'Collaborator',
    email: json['email'] as String? ?? '',
    role: json['role'] as String? ?? 'Member',
    status: json['status'] as String? ?? 'Active',
    totalContributed: (json['totalContributed'] as num?)?.toDouble() ?? 0.0,
    totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
    joinedAt: json['joinedAt'] != null
        ? DateTime.tryParse(json['joinedAt'].toString()) ?? DateTime.now()
        : DateTime.now(),
    avatarUrl: json['avatarUrl'] as String?,
  );

  SharedWalletMember copyWith({
    String? id,
    int? userId,
    String? displayName,
    String? email,
    String? role,
    String? status,
    double? totalContributed,
    double? totalSpent,
    DateTime? joinedAt,
    String? avatarUrl,
  }) =>
      SharedWalletMember(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        displayName: displayName ?? this.displayName,
        email: email ?? this.email,
        role: role ?? this.role,
        status: status ?? this.status,
        totalContributed: totalContributed ?? this.totalContributed,
        totalSpent: totalSpent ?? this.totalSpent,
        joinedAt: joinedAt ?? this.joinedAt,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );
}

/// Spending approval constraints for high-value shared wallet outflows.
class SharedWalletApprovalRule {
  final bool requiresApproval;
  final double thresholdAmount;
  final int minApprovers;

  const SharedWalletApprovalRule({
    this.requiresApproval = false,
    this.thresholdAmount = 1000000.0,
    this.minApprovers = 1,
  });

  Map<String, dynamic> toJson() => {
    'requiresApproval': requiresApproval,
    'thresholdAmount': thresholdAmount,
    'minApprovers': minApprovers,
  };

  factory SharedWalletApprovalRule.fromJson(Map<String, dynamic> json) => SharedWalletApprovalRule(
    requiresApproval: json['requiresApproval'] as bool? ?? false,
    thresholdAmount: (json['thresholdAmount'] as num?)?.toDouble() ?? 1000000.0,
    minApprovers: (json['minApprovers'] as num?)?.toInt() ?? 1,
  );
}

/// Activity / audit log entry specific to a shared wallet's collaborative transactions.
class SharedWalletActivityItem {
  final String id;
  final String pocketId;
  final String memberName;
  final String type; // 'deposit', 'expense', 'member_joined', 'rule_updated'
  final String description;
  final double? amount;
  final DateTime timestamp;

  const SharedWalletActivityItem({
    required this.id,
    required this.pocketId,
    required this.memberName,
    required this.type,
    required this.description,
    this.amount,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'pocketId': pocketId,
    'memberName': memberName,
    'type': type,
    'description': description,
    if (amount != null) 'amount': amount,
    'timestamp': timestamp.toIso8601String(),
  };

  factory SharedWalletActivityItem.fromJson(Map<String, dynamic> json) => SharedWalletActivityItem(
    id: json['id']?.toString() ?? '',
    pocketId: json['pocketId']?.toString() ?? '',
    memberName: json['memberName'] as String? ?? 'Member',
    type: json['type'] as String? ?? 'activity',
    description: json['description'] as String? ?? '',
    amount: (json['amount'] as num?)?.toDouble(),
    timestamp: json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
        : DateTime.now(),
  );
}

/// Full aggregate model for a Shared Wallet.
class SharedWallet {
  final String id;
  final String name;
  final PocketType type;
  final double balance;
  final String currency;
  final String? institutionId;
  final String myRole; // 'Owner', 'Admin', 'Member', 'Viewer'
  final double monthlySpendingLimit;
  final double currentMonthSpent;
  final SharedWalletApprovalRule approvalRule;
  final List<SharedWalletMember> members;
  final List<SharedWalletActivityItem> recentActivities;

  const SharedWallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.currency = 'IDR',
    this.institutionId,
    this.myRole = 'Owner',
    this.monthlySpendingLimit = 0.0,
    this.currentMonthSpent = 0.0,
    this.approvalRule = const SharedWalletApprovalRule(),
    this.members = const [],
    this.recentActivities = const [],
  });

  int get memberCount => members.length;
  bool get hasSpendingLimit => monthlySpendingLimit > 0.0;
  double get spendingLimitProgress => hasSpendingLimit
      ? (currentMonthSpent / monthlySpendingLimit).clamp(0.0, 1.0)
      : 0.0;
  bool get isOverSpendingLimit => hasSpendingLimit && currentMonthSpent > monthlySpendingLimit;

  Pocket toPocket() => Pocket(
    id: id,
    name: name,
    type: type,
    balance: balance,
    currency: currency,
    institutionId: institutionId,
    isShared: true,
    memberCount: members.length,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'balance': balance,
    'currency': currency,
    if (institutionId != null) 'institutionId': institutionId,
    'myRole': myRole,
    'monthlySpendingLimit': monthlySpendingLimit,
    'currentMonthSpent': currentMonthSpent,
    'approvalRule': approvalRule.toJson(),
    'members': members.map((m) => m.toJson()).toList(),
    'recentActivities': recentActivities.map((a) => a.toJson()).toList(),
  };

  factory SharedWallet.fromJson(Map<String, dynamic> json) {
    return SharedWallet(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Shared Wallet',
      type: json['type'] == 'bank'
          ? PocketType.bank
          : (json['type'] == 'ewallet' ? PocketType.ewallet : PocketType.cash),
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'IDR',
      institutionId: json['institutionId']?.toString(),
      myRole: json['myRole'] as String? ?? 'Owner',
      monthlySpendingLimit: (json['monthlySpendingLimit'] as num?)?.toDouble() ?? 0.0,
      currentMonthSpent: (json['currentMonthSpent'] as num?)?.toDouble() ?? 0.0,
      approvalRule: json['approvalRule'] != null
          ? SharedWalletApprovalRule.fromJson(json['approvalRule'] as Map<String, dynamic>)
          : const SharedWalletApprovalRule(),
      members: (json['members'] as List<dynamic>?)
              ?.map((m) => SharedWalletMember.fromJson(m as Map<String, dynamic>))
              .toList() ??
          const [],
      recentActivities: (json['recentActivities'] as List<dynamic>?)
              ?.map((a) => SharedWalletActivityItem.fromJson(a as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  SharedWallet copyWith({
    String? id,
    String? name,
    PocketType? type,
    double? balance,
    String? currency,
    String? institutionId,
    String? myRole,
    double? monthlySpendingLimit,
    double? currentMonthSpent,
    SharedWalletApprovalRule? approvalRule,
    List<SharedWalletMember>? members,
    List<SharedWalletActivityItem>? recentActivities,
  }) =>
      SharedWallet(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        balance: balance ?? this.balance,
        currency: currency ?? this.currency,
        institutionId: institutionId ?? this.institutionId,
        myRole: myRole ?? this.myRole,
        monthlySpendingLimit: monthlySpendingLimit ?? this.monthlySpendingLimit,
        currentMonthSpent: currentMonthSpent ?? this.currentMonthSpent,
        approvalRule: approvalRule ?? this.approvalRule,
        members: members ?? this.members,
        recentActivities: recentActivities ?? this.recentActivities,
      );
}
