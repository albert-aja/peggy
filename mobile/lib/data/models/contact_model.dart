/// Model representing a user contact relationship.
class ContactModel {
  final int id;
  final int contactUserId;
  final String status; // 'pending', 'accepted', 'blocked'
  final int requestedBy;
  final bool isRequester;
  final int? blockedBy;
  final String displayName;
  final String userCode;
  final String? email;
  final DateTime? createTime;

  const ContactModel({
    required this.id,
    required this.contactUserId,
    required this.status,
    required this.requestedBy,
    required this.isRequester,
    this.blockedBy,
    required this.displayName,
    required this.userCode,
    this.email,
    this.createTime,
  });

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['createTime'] != null) {
      parsedDate = DateTime.tryParse(json['createTime'].toString());
    }

    return ContactModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      contactUserId: json['contactUserId'] is int
          ? json['contactUserId'] as int
          : int.tryParse(json['contactUserId']?.toString() ?? '0') ?? 0,
      status: json['status'] as String? ?? 'pending',
      requestedBy: json['requestedBy'] is int
          ? json['requestedBy'] as int
          : int.tryParse(json['requestedBy']?.toString() ?? '0') ?? 0,
      isRequester: json['isRequester'] as bool? ?? false,
      blockedBy: json['blockedBy'] != null
          ? (json['blockedBy'] is int ? json['blockedBy'] as int : int.tryParse(json['blockedBy'].toString()))
          : null,
      displayName: json['displayName'] as String? ?? 'User ${json['contactUserId']}',
      userCode: json['userCode'] as String? ?? 'US-${json['contactUserId']}',
      email: json['email'] as String?,
      createTime: parsedDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'contactUserId': contactUserId,
        'status': status,
        'requestedBy': requestedBy,
        'isRequester': isRequester,
        'blockedBy': blockedBy,
        'displayName': displayName,
        'userCode': userCode,
        'email': email,
        'createTime': createTime?.toIso8601String(),
      };
}
