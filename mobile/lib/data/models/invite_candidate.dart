/// Candidate user representation for pocket invitation and contact selection.
class InviteCandidate {
  final int userId;
  final String displayName;
  final String userCode;
  final String? email;
  final String? avatarUrl;
  final bool isContact;
  final DateTime? lastInteractedAt;
  final int interactionCount;
  final double score;
  String selectedRole;

  InviteCandidate({
    required this.userId,
    required this.displayName,
    required this.userCode,
    this.email,
    this.avatarUrl,
    this.isContact = false,
    this.lastInteractedAt,
    this.interactionCount = 0,
    this.score = 0.0,
    this.selectedRole = 'member',
  });

  factory InviteCandidate.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['lastInteractedAt'] != null) {
      parsedDate = DateTime.tryParse(json['lastInteractedAt'].toString());
    }

    return InviteCandidate(
      userId: json['userId'] is int
          ? json['userId'] as int
          : int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      displayName: json['displayName'] as String? ?? 'User ${json['userId']}',
      userCode: json['userCode'] as String? ?? 'US-${json['userId']}',
      email: json['email'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      isContact: json['isContact'] as bool? ?? false,
      lastInteractedAt: parsedDate,
      interactionCount: (json['interactionCount'] as num?)?.toInt() ?? 0,
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      selectedRole: 'member',
    );
  }

  Map<String, dynamic> toInviteePayload() => {
        'user_id': userId,
        'role': selectedRole,
      };

  InviteCandidate copyWith({
    int? userId,
    String? displayName,
    String? userCode,
    String? email,
    String? avatarUrl,
    bool? isContact,
    DateTime? lastInteractedAt,
    int? interactionCount,
    double? score,
    String? selectedRole,
  }) {
    return InviteCandidate(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      userCode: userCode ?? this.userCode,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isContact: isContact ?? this.isContact,
      lastInteractedAt: lastInteractedAt ?? this.lastInteractedAt,
      interactionCount: interactionCount ?? this.interactionCount,
      score: score ?? this.score,
      selectedRole: selectedRole ?? this.selectedRole,
    );
  }
}

/// Input model for inviting a user into a shared pocket.
class PocketInviteeInput {
  final int userId;
  final String role;

  const PocketInviteeInput({
    required this.userId,
    this.role = 'member',
  });

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'role': role,
      };
}
